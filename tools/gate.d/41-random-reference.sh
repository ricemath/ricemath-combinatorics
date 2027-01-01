# Each run draws new inputs and compares with mpmath at 50 digits.
require_tools python3 || exit 1
step "Random C inputs against independent references"
python3 -I tools/random_check.py --reference --complete
