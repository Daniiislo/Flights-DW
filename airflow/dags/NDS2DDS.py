from airflow import DAG
from airflow.operators.python import PythonOperator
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

default_args = {
    "owner": "airflow",
    "retries": 0,
    "on_failure_callback": notify_email, 
}

def run_ssis_package():
    print(f"=== Connect WinRM to Windows ===")
    session = winrm.Session(
        f'http://{IP_WINDOWS}:5985/wsman',
        auth=(USERNAME, PASSWORD)
    )

    full_path = os.path.join(SSIS_PATH, "NDS2DDS", "NDS2DDS.dtsx")
    full_path = full_path.replace('/', '\\')

    cmd = rf'cmd /c ""C:\Program Files\Microsoft SQL Server\170\DTS\Binn\DTExec.exe" /FILE "{full_path}" /REPORTING V"'

    print(f"Command: {cmd}")

    result = session.run_cmd(cmd)

    print("----- STDOUT -----")
    print(result.std_out.decode())
    print("----- STDERR -----")
    print(result.std_err.decode())

    if result.status_code != 0:
        raise Exception(f"SSIS package failed with exit code {result.status_code}")

    print(f"=== Package executed successfully ===")
    return "OK"


with DAG(
    dag_id="ssis_nds2dds_package",
    description=f"Run SSIS NDS2DDS packages via WinRM",
    start_date=datetime(2025, 12, 1),
    schedule_interval="@daily",
    catchup=False,
    tags=["ssis", "winrm", "etl", "dds"],
    default_args=default_args
) as dag:
    tasks = PythonOperator(
        task_id="NDS2DDS_dtsx",
        python_callable=run_ssis_package
    )