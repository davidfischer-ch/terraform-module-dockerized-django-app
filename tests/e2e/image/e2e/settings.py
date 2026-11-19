"""Settings read from the .env file the module mounts beside this one."""

import os
from pathlib import Path

from dotenv import load_dotenv

load_dotenv(Path(__file__).with_name('.env'))

ALLOWED_HOSTS = os.environ['DOMAINS'].split()
CELERY_BROKER_URL = (
    f'redis://:{os.environ["BROKER_PASSWORD"]}@{os.environ["BROKER_HOST"]}:'
    f'{os.environ["BROKER_PORT"]}/{os.environ["BROKER_INDEX"]}'
)
DATABASES = {
    'default': {'ENGINE': 'django.db.backends.sqlite3', 'NAME': os.environ['DATABASE_NAME']},
}
DEBUG = os.environ['DEBUG'] == 'True'
DEFAULT_AUTO_FIELD = 'django.db.models.BigAutoField'
INSTALLED_APPS = [
    'django.contrib.admin',
    'django.contrib.auth',
    'django.contrib.contenttypes',
    'django.contrib.messages',
    'django.contrib.sessions',
    'django.contrib.staticfiles',
]
MEDIA_ROOT = os.environ['MEDIA_ROOT']
MIDDLEWARE = [
    'django.contrib.sessions.middleware.SessionMiddleware',
    'django.middleware.csrf.CsrfViewMiddleware',
    'django.contrib.auth.middleware.AuthenticationMiddleware',
    'django.contrib.messages.middleware.MessageMiddleware',
]
ROOT_URLCONF = 'e2e.urls'
SECRET_KEY = os.environ['SECRET_KEY']
STATIC_ROOT = os.environ['STATIC_ROOT']
STATIC_URL = '/static/'
TEMPLATES = [
    {
        'APP_DIRS': True,
        'BACKEND': 'django.template.backends.django.DjangoTemplates',
        'OPTIONS': {
            'context_processors': [
                'django.contrib.auth.context_processors.auth',
                'django.contrib.messages.context_processors.messages',
                'django.template.context_processors.request',
            ],
        },
    },
]
