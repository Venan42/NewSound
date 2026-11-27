FROM python:3.12-slim

WORKDIR /servico

COPY servicos/equipamentos/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY core/ core/
COPY servicos/equipamentos/app.py .

EXPOSE 5000
CMD ["python", "app.py"]