"""Provisional Indonesian spellings; listener approval is recorded separately."""
LETTER_INPUTS = {'b': ['bé', 'beh'], 'h': ['ha', 'haa'], 'w': ['wé', 'weh'], 'k': ['ka', 'kaa']}
REVIEW_RATES = ['+0%', '-5%', '-10%']


def speech_input(key, text):
    return LETTER_INPUTS[key][0] if key in LETTER_INPUTS else text.lower() + '.'


def speech_rate(key):
    return '+0%' if key in LETTER_INPUTS else '-10%'
