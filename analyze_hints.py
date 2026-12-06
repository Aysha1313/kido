import json

with open('assets/levels.json', 'r') as f:
    data = json.load(f)

hints = set()
for lg in data:
    if not isinstance(lg, list): continue
    for p in lg:
        if not isinstance(p, dict) or not p.get('IsTrumpGame'): continue
        hints.add(p.get('Hint'))

for h in sorted(list(hints)):
    print(h)
