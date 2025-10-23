from flask import Flask
import psycopg2
import os

app = Flask(__name__)

@app.route('/')
def index():
    try:
        conn = psycopg2.connect(
            dbname=os.getenv('POSTGRES_DB'),
            user=os.getenv('POSTGRES_USER'),
            password=os.getenv('POSTGRES_PASSWORD'),
            host='db'
        )
        return "Conexão com o banco bem-sucedida!"
    except Exception as e:
        return f"Erro de conexão: {e}"
    
if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)