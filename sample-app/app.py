from flask import Flask

app = Flask(__name__)


@app.route("/")
def hello():
    return {"message": "Hello from the Docker Sandboxes demo app!"}


@app.route("/health")
def health():
    return {"status": "ok"}


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
