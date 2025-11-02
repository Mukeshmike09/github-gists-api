from fastapi import FastAPI, HTTPException
import httpx
import uvicorn
from typing import Dict, Any
import os

app = FastAPI(title="GitHub Gists API", version="1.0.0")

GITHUB_API_URL = "https://api.github.com/users/{username}/gists"




@app.get("/")
async def root() -> Dict[str, str]:
    """Root endpoint with usage instructions"""
    return {
        "message": "GitHub Gists API",
        "usage": "GET /<username> to fetch public gists"
    }


@app.get("/{username}")
async def get_gists(username: str) -> Dict[str, Any]:
    """
    Fetch public gists for a GitHub user

    - **username**: GitHub username
    """

    async with httpx.AsyncClient(timeout=10.0) as client:
        try:
            url = GITHUB_API_URL.format(username=username)
            response = await client.get(url)

            # Handle different HTTP status codes
            if response.status_code == 404:
                raise HTTPException(
                    status_code=404, detail="GitHub user not found"
                )
            elif response.status_code == 403:
                # GitHub API rate limit exceeded
                raise HTTPException(
                    status_code=429,
                    detail="GitHub API rate limit exceeded. Please try again later."
                )
            elif response.status_code != 200:
                raise HTTPException(
                    status_code=500,
                    detail=f"GitHub API error: {response.status_code}"
                )

            gists = response.json()

            # Handle empty gists case
            if not gists:
                return {
                    "user": username,
                    "total_gists": 0,
                    "message": f"User '{username}' has no public gists",
                    "gists": []
                }

            # Return simplified list of gists
            return {
                "user": username,
                "total_gists": len(gists),
                "gists": [
                    {
                        "id": gist["id"],
                        "description": gist["description"] or "No description",
                        "url": gist["html_url"]
                    }
                    for gist in gists
                ]
            }

        except httpx.TimeoutException:
            raise HTTPException(
                status_code=504,
                detail="GitHub API request timed out. Please try again."
            )
        except httpx.RequestError as e:
            raise HTTPException(
                status_code=500,
                detail=f"GitHub API connection error: {str(e)}"
            )
        except HTTPException:
            # Re-raise HTTP exceptions (like 404, 429)
            raise
        except Exception:
            raise HTTPException(
                status_code=500,
                detail="Internal server error"
            )


if __name__ == "__main__":
    # Use host from environment variable for security, default to localhost
    # B104 (hardcoded_bind_all_interfaces) - Using environment variable
    host = os.getenv("HOST", "127.0.0.1")
    # Default port changed from 8081 to 8080
    port = int(os.getenv("PORT", "8080"))
    uvicorn.run("main:app", host=host, port=port, reload=True)
