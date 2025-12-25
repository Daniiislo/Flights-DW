from airflow.utils.email import send_email

def notify_email(context):
    dag_id = context["dag"].dag_id
    task_id = context["task_instance"].task_id
    execution_date = context["execution_date"]
    log_url = context["task_instance"].log_url

    subject = f"[AIRFLOW ERROR] DAG {dag_id} failed"
    body = f"""
    <h3>Airflow Task Failed</h3>
    <p><b>DAG:</b> {dag_id}</p>
    <p><b>Task:</b> {task_id}</p>
    <p><b>Execution date:</b> {execution_date}</p>
    <p><b>Log:</b> <a href="{log_url}">View log</a></p>
    """

    send_email(
        to=["nhyy.204@gmail.com"],  
        subject=subject,
        html_content=body
    )
