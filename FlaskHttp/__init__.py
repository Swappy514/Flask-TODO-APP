import os

import azure.functions as func

os.makedirs("/home/data", exist_ok=True)

from run import app as flask_app

main = func.WsgiMiddleware(flask_app.wsgi_app).main
