import sqlite3
import os
db = 'd:/gaming/trick_solver/.dart_tool/sqflite_common_ffi/databases/trick_solver_levels.db'
conn = sqlite3.connect(db)
c = conn.cursor()
c.execute("SELECT name FROM sqlite_master WHERE type='table'")
print('Tables:', c.fetchall())
try:
    c.execute("SELECT COUNT(*) FROM custom_puzzles")
    print('Count:', c.fetchone()[0])
    c.execute("SELECT level, count(*) FROM custom_puzzles GROUP BY level")
    print('GroupBy:', c.fetchall())
except Exception as e:
    print('Error:', e)
