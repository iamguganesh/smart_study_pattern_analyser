@echo off
echo ========================================
echo FocusMind Backend - Local Setup
echo ========================================
echo.

echo Step 1: Creating virtual environment...
cd backend
python -m venv venv

echo.
echo Step 2: Activating virtual environment...
call venv\Scripts\activate

echo.
echo Step 3: Installing dependencies...
pip install -r requirements.txt

echo.
echo Step 4: Setting up database...
echo Please ensure PostgreSQL is running and you have created the 'focusmind' database.
echo.
echo To create the database, run:
echo   psql -U postgres
echo   CREATE DATABASE focusmind;
echo   \q
echo.
pause

echo.
echo Step 5: Running database migrations...
alembic upgrade head

echo.
echo Step 6: Starting the server...
echo.
echo The API will be available at: http://localhost:8000
echo API Documentation: http://localhost:8000/docs
echo.
uvicorn app.main:app --reload

pause
