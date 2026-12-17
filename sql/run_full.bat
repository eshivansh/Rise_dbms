@echo off
rem Runs RISE_full_code.sql on the local MySQL80 server and saves the output to full_output.txt
cd /d "%~dp0"
echo Enter the MySQL root password when asked.
"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p --force -t < RISE_full_code.sql > full_output.txt 2>&1
echo Done. Output saved in sql\full_output.txt
