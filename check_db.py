import sqlite3
import os
import subprocess

# Check tables in the zero-byte DB file
db_path = r'D:\gaming\trick_solver\trick_solver_levels.db'
table_type = "table"
try:
    conn = sqlite3.connect(db_path)
    c = conn.cursor()
    c.execute('SELECT name FROM sqlite_master WHERE type=?', (table_type,))
    print('Tables in project root DB:', c.fetchall())
    conn.close()
except Exception as e:
    print('Error connecting:', e)

# Get running process details
result = subprocess.run(['tasklist', '/fi', 'imagename eq trick_solver.exe', '/fo', 'list'],
                       capture_output=True, text=True)
print('\nRunning trick_solver.exe processes:')
print(result.stdout[:1000] if result.stdout else '(none)')

# Also check wmic for process path
result2 = subprocess.run(['wmic', 'process', 'where', 'name="trick_solver.exe"', 'get', 'ExecutablePath,WorkingSetSize', '/format:list'],
                        capture_output=True, text=True)
print('\nWMIC info:')
print(result2.stdout[:500] if result2.stdout else '(none)')

# Check the dds.dll in project root vs debug dir
root_dds = r'D:\gaming\trick_solver\dds.dll'
debug_dds = r'D:\gaming\trick_solver\build\windows\x64\runner\Debug\dds.dll'
print('\nProject root dds.dll size:', os.path.getsize(root_dds) if os.path.exists(root_dds) else 'missing')
print('Debug dir dds.dll size:', os.path.getsize(debug_dds) if os.path.exists(debug_dds) else 'missing')
