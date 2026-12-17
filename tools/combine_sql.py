"""Joins the Phase 3 and Phase 4 SQL files into sql/RISE_full_code.sql (run with: mysql -u root -p --force < RISE_full_code.sql)."""
import os
import re

SQL = os.path.join(os.path.dirname(__file__), "..", "sql")
SECTIONS = [
    ("PHASE 3: CREATE TABLES (12 tables in BCNF)", "01_create.sql"),
    ("PHASE 3: INSERT SAMPLE DATA", "02_insert.sql"),
    ("PHASE 3: JOIN QUERIES AND CHECKS (sections 4 and 5 fail on purpose to test constraints)", "03_verify.sql"),
    ("PHASE 4: CURSORS, PROCEDURES, FUNCTIONS AND TRIGGERS", "04_programs.sql"),
    ("PHASE 4: RUNNING THE PROGRAMS (some statements fail on purpose to test error handling)", "05_run.sql"),
]


def body(name):
    t = open(os.path.join(SQL, name), encoding="utf-8").read()
    t = re.sub(r"(?m)^-- RISE Phase \d: .*\n", "", t)
    t = re.sub(r"(?m)^USE rise_db;\n", "", t)
    t = re.sub(r"(?m)^-- shot (\d+): ", r"-- \1. ", t)
    t = re.sub(r"(?m)^-- part \d+: ", "-- ", t)
    if name == "01_create.sql":
        t = t.replace("CREATE DATABASE rise_db;\n", "CREATE DATABASE rise_db;\nUSE rise_db;\n")
    return t.strip() + "\n"


out = ["-- RISE - Educational Demo Stock Trading and AI Learning Platform",
       "-- Shivansh Singla, 2510992681, G11",
       "-- Full SQL code of Phase 3 and Phase 4 (Phase 1 and 2 had no SQL)",
       "-- Run with: mysql -u root -p --force < RISE_full_code.sql", ""]
for title, name in SECTIONS:
    out += ["-- " + "=" * 70, "-- " + title, "-- " + "=" * 70, "", body(name)]
open(os.path.join(SQL, "RISE_full_code.sql"), "w", encoding="utf-8", newline="\n").write("\n".join(out))
print("saved sql/RISE_full_code.sql")
