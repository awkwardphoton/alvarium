"""Experimental features for Alvarium's Python scripts, as the shell sees them.

    from alvarium_experimental import enabled
    if enabled('live-notifications'):
        ...

A feature is on only when this release lists it in experimental/features.json
and it is switched on in Settings › System update (settings.json's
experimental.enabled). See docs/EXPERIMENTAL-FEATURES.md.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def features(root=ROOT):
    """This release's experimental features: [{id, name, description, ...}]."""
    try:
        listed = json.loads((Path(root) / 'experimental/features.json').read_text()).get('features')
    except (OSError, ValueError, AttributeError):
        return []
    return [item for item in listed if isinstance(item, dict) and isinstance(item.get('id'), str)] \
        if isinstance(listed, list) else []


def enabled(feature_id, root=ROOT):
    """Whether the experimental feature `feature_id` is switched on."""
    if not any(item['id'] == feature_id for item in features(root)):
        return False
    try:
        switched = json.loads((Path(root) / 'settings.json').read_text()).get('experimental', {}).get('enabled', {})
    except (OSError, ValueError, AttributeError):
        return False
    return isinstance(switched, dict) and switched.get(feature_id) is True
