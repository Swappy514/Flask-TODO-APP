import os
from threading import Lock

from flask import Flask, jsonify, request

app = Flask(__name__)
tasks = []
next_task_id = 1
tasks_lock = Lock()


@app.get("/")
def index():
    return jsonify(
        name="Azure network lab task API",
        endpoints=["GET /health", "GET /tasks", "POST /tasks", "PATCH /tasks/<id>", "DELETE /tasks/<id>"],
    )


@app.get("/health")
def health():
    return jsonify(status="healthy")


@app.get("/tasks")
def list_tasks():
    with tasks_lock:
        return jsonify(tasks=[dict(task) for task in tasks])


@app.post("/tasks")
def create_task():
    global next_task_id

    payload = request.get_json(silent=True)
    title = payload.get("title") if isinstance(payload, dict) else None
    if not isinstance(title, str) or not title.strip():
        return jsonify(error="A non-empty title is required."), 400

    with tasks_lock:
        task = {"id": next_task_id, "title": title.strip(), "completed": False}
        next_task_id += 1
        tasks.append(task)
    return jsonify(task=task), 201


@app.patch("/tasks/<int:task_id>")
def update_task(task_id):
    payload = request.get_json(silent=True)
    completed = payload.get("completed") if isinstance(payload, dict) else None
    if not isinstance(completed, bool):
        return jsonify(error="A boolean completed value is required."), 400

    with tasks_lock:
        task = next((item for item in tasks if item["id"] == task_id), None)
        if task is None:
            return jsonify(error="Task not found."), 404
        task["completed"] = completed
        return jsonify(task=task)


@app.delete("/tasks/<int:task_id>")
def delete_task(task_id):
    with tasks_lock:
        for index, task in enumerate(tasks):
            if task["id"] == task_id:
                del tasks[index]
                return "", 204
    return jsonify(error="Task not found."), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("PORT", "8080")))
