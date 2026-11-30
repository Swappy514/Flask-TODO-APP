import pytest
from app import create_app, db


@pytest.fixture
def client():
    app = create_app()
    app.config["TESTING"] = True
    app.config["SQLALCHEMY_DATABASE_URI"] = "sqlite:///:memory:"

    with app.app_context():
        db.create_all()
        with app.test_client() as client:
            yield client
        db.session.remove()
        db.drop_all()


def test_app_creation():
    app = create_app()
    assert app is not None
    assert "auth" in app.blueprints
    assert "tasks" in app.blueprints
    assert "profile" in app.blueprints


def test_login_and_register_pages_accessible(client):
    res_login = client.get("/login")
    assert res_login.status_code in (200, 302)

    res_register = client.get("/register")
    assert res_register.status_code in (200, 302)


def test_tasks_route_requires_auth_or_loads(client):
    res = client.get("/")
    assert res.status_code in (200, 302)