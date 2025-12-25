from airflow import DAG
from airflow.operators.python import PythonOperator
from airflow.sensors.external_task import ExternalTaskSensor
from datetime import datetime, timedelta
import winrm
from dotenv import load_dotenv
import os
from utils.send_mail import notify_email

load_dotenv(dotenv_path=os.path.expanduser('~/airflow/.env'))

IP_WINDOWS = os.getenv('IP_WINDOWS')
USERNAME = os.getenv('USERNAME')
PASSWORD = os.getenv('PASSWORD')
SSIS_PATH = os.getenv('SSIS_PATH')
PACKAGES = os.getenv("PACKAGES").split(",")

default_args = {
    "owner": "airflow",
    "retries": 0,
    "on_failure_callback": notify_email, 
}

def run_ssis_package(package_name, subfolder):
    session = winrm.Session(
        f'http://{IP_WINDOWS}:5985/wsman',
        auth=(USERNAME, PASSWORD)
    )

    full_path = os.path.join(SSIS_PATH, subfolder, package_name)
    full_path = full_path.replace('/', '\\')

    cmd = rf'cmd /c ""C:\Program Files\Microsoft SQL Server\170\DTS\Binn\DTExec.exe" /FILE "{full_path}" /REPORTING V"'

    result = session.run_cmd(cmd)

    if result.status_code != 0:
        raise Exception(f"SSIS package {package_name} failed")

    return "OK"


for folder in ["Airlines2NDS", "Airports2NDS", "Flights2NDS"]:
    dag_id = f"ssis_{folder.lower()}_package"

    dag = DAG(
        dag_id=dag_id,
        description=f"Run SSIS {folder} packages via WinRM",
        start_date=datetime(2025, 12, 1),
        schedule="@daily",
        catchup=False,
        tags=["ssis", "etl", folder.lower()],
        default_args=default_args
    )

    with dag:
        tasks = {}
        for pkg in PACKAGES:
            tasks[pkg] = PythonOperator(
                task_id=f"{folder.lower()}_{pkg.replace('.', '_')}",
                python_callable=run_ssis_package,
                op_args=[pkg, folder],
            )

        # Internal flow
        tasks["CSV2DB.dtsx"] >> tasks["Source2Stage.dtsx"] >> tasks["Stage2NDS.dtsx"]

        # External dependencies (ONLY for Flights)
        if folder == "Flights2NDS":
            wait_airlines = ExternalTaskSensor(
                task_id="wait_airlines_stage2nds",
                external_dag_id="ssis_airlines2nds_package",
                external_task_id="airlines2nds_stage2nds_dtsx",
                allowed_states=["success"],
                failed_states=["failed"],
                mode="reschedule",
                poke_interval=60,
                timeout=60 * 60 * 6,
                retries=0,                  
            )

            wait_airports = ExternalTaskSensor(
                task_id="wait_airports_stage2nds",
                external_dag_id="ssis_airports2nds_package",
                external_task_id="airports2nds_stage2nds_dtsx",
                allowed_states=["success"],
                failed_states=["failed"],
                mode="reschedule",
                poke_interval=60,
                timeout=60 * 60 * 6,
                retries=0,                  
            )

            # Flights CSV only runs after both masters are ready
            [wait_airlines, wait_airports] >> tasks["CSV2DB.dtsx"]

    globals()[dag_id] = dag
