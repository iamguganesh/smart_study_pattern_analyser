@echo off
echo ========================================
echo FocusMind Backend - Quick Start
echo ========================================
echo.

echo Checking if Docker is running...
docker info >nul 2>&1
if %errorlevel% neq 0 (
    echo ERROR: Docker is not running. Please start Docker Desktop and try again.
    pause
    exit /b 1
)

echo Docker is running!
echo.

echo Starting backend services...
echo This will:
echo   1. Start PostgreSQL database
echo   2. Run database migrations
echo   3. Start FastAPI backend server
echo.

cd backend
docker-compose up -d

echo.
echo ========================================
echo Backend is starting up!
echo ========================================
echo.
echo API will be available at: http://localhost:8000
echo API Documentation (Swagger): http://localhost:8000/docs
echo API Documentation (ReDoc): http://localhost:8000/redoc
echo.
echo To view logs: docker-compose logs -f backend
echo To stop: docker-compose down
echo.

pause
