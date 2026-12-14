# Adds the cue of each condition to the priming summary files, and numbers the
# repeated targets in the pair list (<lang>_trial_unique.csv) the same way as the
# summaries. No existing value changes.
#
# A word that is the target of two pairs is "word" and "word.1". The summaries
# number it by word_combo in character-code order, separately for related and
# unrelated cues. Use the cue columns, not the ".1", to tell which is which.
#
# Run from 05_Data/data_processing, after the summaries are written:
#   source("add_cue_columns.R"); add_cue_columns("fr")

add_cue_columns <- function(lang, in_dir = "output_data/priming_data",
                            out_dir = in_dir,
                            materials = "../../03_Materials/matched_stimuli") {
  read_text <- function(f) {
    utils::read.csv(f, colClasses = "character", encoding = "UTF-8", check.names = FALSE)
  }
  types <- c("related", "unrelated")
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

  # one row per cue-target pair with data, numbered as the summaries number them
  number_pairs <- function(trials) {
    cells <- data.table::as.data.table(trials)[
      , list(z = mean(as.numeric(target_Z_RT), na.rm = TRUE)),
      by = list(word_combo, cue_word, type, target_word)]
    cells <- as.data.frame(cells)
    cells <- cells[order(cells$target_word, cells$type, cells$word_combo, method = "radix"), ]
    cells$label <- ""
    for (t in types) {
      cells$label[cells$type == t] <- make.unique(cells$target_word[cells$type == t])
    }
    cells
  }

  main_pairs <- NULL
  for (set in c("", "_answered")) {
    trials <- read_text(file.path(in_dir, paste0(lang, set, "_prime_trials.csv")))
    participant <- if (set == "") "keep_participant" else "keep_participant_answered"
    trials <- trials[trials$target_correct %in% "TRUE" & trials$keep_target %in% "keep" &
                       trials[[participant]] %in% "keep", ]
    for (cut in c("", "_no2.5", "_no3.0")) {
      name <- paste0(lang, set, "_prime_summary", cut, ".csv")
      used <- trials
      if (cut != "") {
        used <- used[which(as.numeric(used$target_Z_RT) < as.numeric(sub("_no", "", cut))), ]
      }
      cells <- number_pairs(used)
      if (set == "" && cut == "") main_pairs <- cells
      S <- read_text(file.path(in_dir, name))
      added <- list()
      for (t in types) {
        d <- cells[cells$type == t, ]
        i <- match(S$target_word_unique, d$label)
        # the numbering is right only if each cue reproduces the score in its row
        reported <- suppressWarnings(as.numeric(S[[paste0("avgZ_RT_", t)]]))
        # a word with two cues in one condition and one in the other has that
        # one cue's score on both rows: found by the score
        for (k in which(is.na(i) & !is.na(reported))) {
          word <- sub("\\.[0-9]+$", "", S$target_word_unique[k])
          j <- which(d$target_word == word & abs(d$z - reported[k]) < 1e-8)
          if (length(j) == 1) i[k] <- j
        }
        wrong <- which(!is.na(reported) & !(abs(reported - d$z[i]) < 1e-8 & !is.na(d$z[i])))
        if (length(wrong)) {
          stop(name, ": ", length(wrong), " ", t, " scores do not match their cue, e.g. ",
               S$target_word_unique[wrong[1]])
        }
        added[[paste0("cue_word_", t)]] <- d$cue_word[i]
        added[[paste0("word_combo_", t)]] <- d$word_combo[i]
      }
      added <- as.data.frame(added)[c("cue_word_related", "cue_word_unrelated",
                                      "word_combo_related", "word_combo_unrelated")]
      S <- S[!names(S) %in% names(added)]
      out <- cbind(S[1], added, S[-1])
      # the label and cues are text; the numbers are written as they were read
      utils::write.csv(out, file.path(out_dir, name), row.names = FALSE,
                       quote = 1:5, fileEncoding = "UTF-8")
    }
  }

  # ── the pair list ──
  list_file <- file.path(materials, paste0(sub("_combo$", "", lang), "_trial_unique.csv"))
  U <- read_text(list_file)
  before <- U
  base <- sub("\\.[0-9]+$", "", U$target_word_unique)
  for (t in types) {
    cue_col <- paste0("cue_word_", t)
    combo_col <- paste0("word_combo_", t)
    d <- main_pairs[main_pairs$type == t, ]
    i <- match(U$target_word_unique, d$label)
    changed <- which(!is.na(i) & tolower(U[[combo_col]]) != tolower(d$word_combo[i]))
    for (word in unique(base[changed])) {
      rows <- which(base == word)
      with_data <- rows[!is.na(i[rows])]
      # pairs without data keep a place among the labels the data does not use
      spare <- which(!tolower(before[[combo_col]][rows]) %in% tolower(d$word_combo[i[with_data]]))
      free <- setdiff(rows, with_data)
      U[[cue_col]][with_data] <- d$cue_word[i[with_data]]
      U[[combo_col]][with_data] <- d$word_combo[i[with_data]]
      for (k in seq_along(free)) {
        U[[cue_col]][free[k]] <- before[[cue_col]][rows][spare][k]
        U[[combo_col]][free[k]] <- before[[combo_col]][rows][spare][k]
      }
    }
    dropped <- setdiff(tolower(before[[combo_col]]), tolower(U[[combo_col]]))
    if (length(dropped)) message(lang, " ", t, " pairs replaced by the pair in the data: ",
                                 paste(dropped, collapse = ", "))
    # the cue written next to a pair is that pair's cue (one Chinese row had the
    # pair itself in the cue column)
    j <- match(tolower(U[[combo_col]]), tolower(d$word_combo))
    wrong <- which(!is.na(j) & tolower(U[[cue_col]]) != tolower(d$cue_word[j]))
    if (length(wrong)) message(lang, " ", t, " cues corrected: ",
                               paste(U[[cue_col]][wrong], "->", d$cue_word[j][wrong], collapse = ", "))
    U[[cue_col]][wrong] <- d$cue_word[j][wrong]
    if (anyNA(U[[combo_col]])) stop(lang, ": a ", t, " pair was lost from the pair list")
  }
  n <- sum(rowSums(U != before) > 0)
  if (n) data.table::fwrite(U, list_file)
  message(lang, ": 6 summaries written, ", n, " pair-list rows changed")
  invisible(n)
}
