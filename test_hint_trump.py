import json
import re

with open('assets/levels.json', 'r') as f:
    data = json.load(f)

for lg in data:
    if not isinstance(lg, list): continue
    for p in lg:
        if not isinstance(p, dict) or not p.get('IsTrumpGame'): continue
        hint = p.get('Hint', '')
        
        match = re.search(r'([HSDC])-', hint)
        if match:
            trump_suit = match.group(1)
            print(f"ID {p.get('Id')} -> Trump: {trump_suit} (Hint: {hint})")
        else:
            print(f"ID {p.get('Id')} -> Trump: UNKNOWN (Hint: {hint})")
