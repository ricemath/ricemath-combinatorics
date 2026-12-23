Review finding: gate failed on gray_test.go float-shape test (wrong, hacky). 
Fix: removed TestReplayGrayEncodeFloatShape (string replay of gray_encode already covers all 67 rows) and the now-unused replayFloat (staticcheck U1000).
Next: run tools/gate.sh to GATE GREEN, commit.
