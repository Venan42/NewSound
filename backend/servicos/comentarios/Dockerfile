FROM python:3.12-slim

WORKDIR /servico

COPY compras/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY core/ core/
COPY compras/app.py .

EXPOSE 5000
CMD ["python", "app.py"]