import pickle
import json
import sys
from pathlib import Path

src = Path(sys.argv[1]) if len(sys.argv) > 1 else Path('assets/models/tokenizer.pkl')
dst = Path(sys.argv[2]) if len(sys.argv) > 2 else Path('assets/models/tokenizer.json')

if not src.exists():
    print('Source not found:', src)
    sys.exit(2)

with src.open('rb') as f:
    try:
        obj = pickle.load(f)
    except Exception as e:
        # try latin1 encoding for legacy pickles
        f.seek(0)
        obj = pickle.load(f, encoding='latin1')

# Determine mapping
if hasattr(obj, 'word_index'):
    data = {'word_index': obj.word_index}
elif isinstance(obj, dict):
    # assume it's already a mapping
    # ensure values are ints
    data = {'word_index': {k: int(v) for k, v in obj.items()}}
else:
    # Try to access __dict__ or get config
    maybe = getattr(obj, '__dict__', None)
    if maybe and 'word_index' in maybe:
        data = {'word_index': maybe['word_index']}
    else:
        raise SystemExit('Could not find word_index in tokenizer object')

# Ensure destination dir exists
dst.parent.mkdir(parents=True, exist_ok=True)

with dst.open('w', encoding='utf-8') as f:
    json.dump(data, f, ensure_ascii=False)

print('Wrote', dst)
