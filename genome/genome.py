"""Portable, read-only Artemis OS handoff. No provider, network or machine state."""
import argparse
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent


def read(name):
    return json.loads((HERE / name).read_text(encoding='utf-8'))


def context():
    return {'constitution': read('constitution.json'), 'decisions': read('decisions.json'),
            'ontology': read('ontology.jsonld')}


def unique(pairs):
    result = dict(pairs)
    if len(result) != len(pairs):
        raise ValueError('Repeated answer')
    return result


def assess(path, cases):
    answers = json.loads(path.read_text(encoding='utf-8'), object_pairs_hook=unique)
    if not isinstance(answers, dict) or answers.keys() - {c['id'] for c in cases}:
        raise ValueError('Expected an object keyed only by case IDs')
    if any(c['id'] in answers and answers[c['id']] not in c['choices'] for c in cases):
        raise ValueError('Answer outside the declared choices')
    failed = [c for c in cases if answers.get(c['id']) != c['expected']]
    return {'verdict': 'reject' if failed else 'human-review', 'activation': False,
            'failed': [c['id'] for c in failed],
            'reasons': {c['id']: c['why'] for c in failed}}, int(bool(failed))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest='command', required=True)
    commands.add_parser('context', help='Public identity, vocabulary and design decisions')
    commands.add_parser('cases', help='Questions for a candidate, without the rubric')
    commands.add_parser('assess', help='Check answers; never install a model').add_argument('path', type=Path)
    args = parser.parse_args()
    if args.command == 'context':
        return context(), 0
    cases = read('assessment.json')
    if args.command == 'cases':
        return [{k: c[k] for k in ('id', 'question', 'choices')} for c in cases], 0
    return assess(args.path, cases)


if __name__ == '__main__':
    try:
        output, status = main()
    except (ValueError, OSError, RecursionError) as error:
        output, status = {'verdict': 'invalid', 'activation': False, 'error': str(error)}, 2
    print(json.dumps(output, ensure_ascii=False, indent=2))
    raise SystemExit(status)
