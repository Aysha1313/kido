import json
import re

with open('assets/levels.json', 'r') as f:
    data = json.load(f)

for lg in data:
    if not isinstance(lg, list): continue
    for p in lg:
        if not isinstance(p, dict) or not p.get('IsTrumpGame'): continue
        
        how_to_play_str = p.get('HowToPlay', '[]')
        try:
            h2p = json.loads(how_to_play_str)
            trump_slots = []
            for trick in h2p:
                if not isinstance(trick, list): continue
                for slot in trick:
                    if isinstance(slot, dict) and slot.get('suite') == 'T':
                        trump_slots.append(slot.get('value'))
            if trump_slots:
                print(f"ID {p.get('Id')} Hint {p.get('Hint')} TrumpSlots {trump_slots}")
        except:
            pass

