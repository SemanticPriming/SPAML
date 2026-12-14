# Stimulus corrections found after data collection

These two tables list updates based on typos or other issues (i.e., nonwords that are likely not nonwords) found in the SPAML stimuli after data collection and during the setup for part two of the SPAML. 

**The data and stimuli in the v1.0.3 release are unchanged: they show what
participants saw.** Use the tables to exclude or respell items in your own
analysis, or when reusing the stimuli.

- `word_corrections.csv`: real words. `spaml_word` is what participants saw and
  `corrected_word` the correction.
- `nonword_corrections.csv`: made-up words that are, or probably are, real words
  or had strange characters. `spaml_nonword` is what participants saw,
  `corrected_nonword` the replacement and `paired_word` the word it was built
  from. An empty `corrected_nonword` means no replacement has been chosen yet.
  `confidence`, `accuracy` (the share of answers that called it a nonword), `n`,
  `evidence` and the subtitle counts show why it was flagged.
- `carry_over_spaml_data`: TRUE if the SPAML responses can be counted for the
  corrected form (the same word, respelled), FALSE if they belong only to the
  form that was shown.

Priming scores use pairs of real words, so the nonword rows do not affect them.
