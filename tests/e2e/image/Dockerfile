# A minimal Django project laid out as the module expects: manage.py in the working directory and
# the settings reading /home/app/src/<project_name>/.env.
ARG BASE=python:3.13.9-slim
FROM ${BASE}

RUN pip install --no-cache-dir \
  celery==5.6.3 Django==6.0.10 python-dotenv==1.2.2 redis==7.4.1 uvicorn==0.52.4

WORKDIR /home/app/src
COPY manage.py ./
COPY e2e/ e2e/
