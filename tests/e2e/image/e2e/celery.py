import os

from celery import Celery

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'e2e.settings')

app = Celery('e2e')
app.config_from_object('django.conf:settings', namespace='CELERY')
