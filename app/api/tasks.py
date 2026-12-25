from typing import Annotated, Literal
from fastapi import APIRouter, Depends, Path, Response
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.schemas.task import TaskInput, TaskOut
from app.services import tasks as service

router = APIRouter(prefix="/tasks", tags=["Tasks"])
DB = Annotated[Session, Depends(get_db)]
not_found = {404: {"description": "Задача не найдена"}}
conflict = {409: {"description": "Нарушено ограничение базы данных"}}
no_profile = {503: {"description": "Не подготовлен демонстрационный профиль"}}


@router.get("", response_model=list[TaskOut])
def list_tasks(db: DB, status: Literal["new", "in_progress", "done"] | None = None):
    return service.list_tasks(db, status)


@router.post("", response_model=TaskOut, status_code=201, responses=conflict | no_profile)
def create_task(payload: TaskInput, db: DB):
    return service.create_task(db, payload)


@router.get("/{task_id}", response_model=TaskOut, responses=not_found)
def read_task(db: DB, task_id: int = Path(gt=0)):
    return service.find_task(db, task_id)


@router.put("/{task_id}", response_model=TaskOut, responses=not_found | conflict)
def replace_task(payload: TaskInput, db: DB, task_id: int = Path(gt=0)):
    return service.replace_task(db, task_id, payload)


@router.delete("/{task_id}", status_code=204, response_class=Response, responses=not_found | conflict)
def delete_task(db: DB, task_id: int = Path(gt=0)) -> Response:
    service.delete_task(db, task_id)
    return Response(status_code=204)
