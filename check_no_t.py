import json
import re

with open('assets/levels.json', 'r') as f:
    data = json.load(f)

for lg in data:
    if not isinstance(lg, list): continue
    for p in lg:
        if isinstance(p, dict) and p.get('IsTrumpGame'):
            h2p = p.get('HowToPlay', '')
            if '"suite":"T"' not in h2p and '"suite":"T*"' not in h2p:
                hint = p.get('Hint', '')
                if not re.search(r'([HSDC])-', hint):
                    print(f"FAILED: ID {p.get('Id')} Hint: {hint}")
