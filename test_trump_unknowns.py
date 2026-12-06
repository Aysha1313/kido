import json

with open('assets/levels.json', 'r') as f:
    data = json.load(f)

for lg in data:
    if not isinstance(lg, list): continue
    for p in lg:
        if not isinstance(p, dict) or not p.get('IsTrumpGame'): continue
        hint = p.get('Hint', '')
        import re
        if not re.search(r'([HSDC])-', hint):
            print(f"ID {p.get('Id')} Hint: {hint} Cards: {p.get('Cards')}")
