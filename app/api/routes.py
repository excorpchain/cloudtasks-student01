from fastapi import APIRouter

router = APIRouter()


@router.get("/")
def root():
    return {"service": "CloudTasks", "version": "0.4.2"}


@router.get("/health")
def health():
    return {"status": "ok"}


@router.get("/about")
def about():
    return {
        "service": "CloudTasks",
        "purpose": "Учебный сервис управления задачами",
        "stage": "Контейнеризация приложения и базы данных",
    }


@router.get("/info")
def project_info():
    return {
        "project": "CloudTasks",
        "author": "student01",
        "lesson": 4,
        "description": "Учебный облачный сервис для управления задачами",
    }
