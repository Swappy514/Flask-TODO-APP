import unittest

from azure_lab.app import app, tasks


class TaskApiTests(unittest.TestCase):
    def setUp(self):
        self.client = app.test_client()
        tasks.clear()

    def test_health_endpoint(self):
        response = self.client.get("/health")

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.get_json(), {"status": "healthy"})

    def test_task_lifecycle_and_validation(self):
        invalid = self.client.post("/tasks", json={"title": "  "})
        created = self.client.post("/tasks", json={"title": "  Check routing  "})

        self.assertEqual(invalid.status_code, 400)
        self.assertEqual(created.status_code, 201)
        task = created.get_json()["task"]
        self.assertEqual(task["title"], "Check routing")

        updated = self.client.patch(f"/tasks/{task['id']}", json={"completed": True})
        self.assertEqual(updated.status_code, 200)
        self.assertTrue(updated.get_json()["task"]["completed"])

        deleted = self.client.delete(f"/tasks/{task['id']}")
        missing = self.client.get("/tasks")
        self.assertEqual(deleted.status_code, 204)
        self.assertEqual(missing.get_json(), {"tasks": []})


if __name__ == "__main__":
    unittest.main()
