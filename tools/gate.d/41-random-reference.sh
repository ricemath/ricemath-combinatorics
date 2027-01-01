# Each run draws new inputs and compares with mpmath at 50 digits.
need python3
step "Random C inputs against independent references"
python3 -I tools/random_check.py --reference --complete
