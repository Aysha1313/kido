import json
with open('assets/levels.json', 'r') as f:
    data = json.load(f)
for lg in data:
    if not isinstance(lg, list): continue
    for p in lg:
        if isinstance(p, dict) and p.get('Id') in {642, 341}:
            print(f"ID {p.get('Id')} Hint: {p.get('Hint')}")
            print(f"Cards: {p.get('Cards')}")
            print(f"Solutions: {p.get('Solutions')}")
