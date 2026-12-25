from typing import Literal
from fastapi import APIRouter, Path, Response
from app.api.dependencies import DB, CurrentUser
from app.schemas.task import TaskInput, TaskOut
from app.services import tasks as service

router = APIRouter(prefix="/tasks", tags=["Tasks"], responses={401: {"description": "Требуется вход"}})
no_access = {403: {"description": "Чужая задача"}, 404: {"description": "Задача не найдена"}}
conflict = {409: {"description": "Нарушено ограничение базы данных"}}


@router.get("", response_model=list[TaskOut])
def list_tasks(db: DB, user: CurrentUser, status: Literal["new", "in_progress", "done"] | None = None):
    return service.list_tasks(db, status, user)


@router.post("", response_model=TaskOut, status_code=201, responses=conflict)
def create_task(payload: TaskInput, db: DB, user: CurrentUser):
    return service.create_task(db, payload, user)


@router.get("/{task_id}", response_model=TaskOut, responses=no_access)
def read_task(db: DB, user: CurrentUser, task_id: int = Path(gt=0)):
    return service.find_task(db, task_id, user)


@router.put("/{task_id}", response_model=TaskOut, responses=no_access | conflict)
def replace_task(payload: TaskInput, db: DB, user: CurrentUser, task_id: int = Path(gt=0)):
    return service.replace_task(db, task_id, payload, user)


@router.delete("/{task_id}", status_code=204, response_class=Response, responses=no_access | conflict)
def delete_task(db: DB, user: CurrentUser, task_id: int = Path(gt=0)) -> Response:
    service.delete_task(db, task_id, user)
    return Response(status_code=204)
