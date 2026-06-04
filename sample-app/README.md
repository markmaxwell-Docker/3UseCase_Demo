# sample-app

A deliberately tiny Flask service used as the **demo target** for Docker Sandboxes.
It exists so the agent has something real to build, run, and test inside the sandbox.

## Run the tests
```bash
pip install -r requirements.txt
pytest -q
```

## Build & run as a container (this is what you do *inside* the sandbox)
```bash
docker build -t demo-app .
docker run --rm -p 8080:8080 demo-app
# then: curl localhost:8080  ->  {"message":"Hello from the Docker Sandboxes demo app!"}
```
