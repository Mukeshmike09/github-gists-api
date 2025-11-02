# GitHub Gists API

A simple HTTP API that fetches GitHub users' public gists using FastAPI.

## Quick Start

```bash
# Build and run with Docker
docker build -t github-gists-api .
docker run -d -p 8080:8080 --name github-api github-gists-api
```

## Testing

```bash
# Start the API container first
docker run -d -p 8080:8080 --name github-api github-gists-api

# Install test dependencies
pip install robotframework robotframework-requests

# Run automated tests
robot --outputdir test-results test_api.robot

# Manual testing
curl http://localhost:8080/octocat        # Valid user
curl http://localhost:8080/invaliduser    # Returns 404

# Cleanup
docker stop github-api && docker rm github-api
```




