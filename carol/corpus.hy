;;; carol/corpus.hy
;;; Parse public-domain Christmas carols (Project Gutenberg texts in data/raw/)
;;; into clean stanza verses, saved to data/carols.json.
;;;
;;; Hy is a Lisp that compiles to Python: defn defines functions, setv binds,
;;; and anything you can call in Python you can call here.

(import json re)
(import pathlib [Path])
(import builtins [getattr])

(setv RAW-DIR (Path "data/raw"))
(setv OUT-FILE (Path "data/carols.json"))

;; Long prose lines betray paragraphs, not verse.
(setv MAX-LINE-CHARS 64)
(setv MIN-LINES 3)
(setv MAX-LINES 10)

(defn strip-gutenberg [text]
  "Keep only the body between the *** START / *** END markers."
  (setv start (re.search r"\*\*\*\s*START OF[^*]*\*\*\*" text))
  (setv end (re.search r"\*\*\*\s*END OF[^*]*\*\*\*" text))
  (if (and start end)
      (cut text (.end start 0) (.start end 0))
      text))

(defn clean-line [line]
  "Normalize one physical line: drop markup, italics, illustration notes."
  (setv s (.strip line))
  (setv s (re.sub r"\[Illustration[^\]]*\]" "" s))
  (setv s (re.sub r"_([^_]*)_" "\\1" s))
  (setv s (re.sub r"\s+" " " s))
  s)

(defn letter-ratio-upper [s]
  "Fraction of alphabetic characters that are uppercase."
  (setv letters (lfor c s :if (.isalpha c) c))
  (if letters
      (/ (sum (lfor c letters (if (.isupper c) 1 0)))
         (len letters))
      0.0))

(defn heading? [block]
  "A standalone short mostly-uppercase line is a carol title."
  (setv lines (lfor l (.split block "\n") (clean-line l)))
  (setv lines (lfor l lines :if l l))
  (if (and (= 1 (len lines))
           (>= (len (get lines 0)) 3)
           (<= (len (get lines 0)) 70)
           (>= (letter-ratio-upper (get lines 0)) 0.6))
      (get lines 0)
      None))

(defn poetic? [lines]
  "Does this block read like a stanza rather than a paragraph?"
  (and (>= (len lines) MIN-LINES)
       (<= (len lines) MAX-LINES)
       (>= (/ (sum (lfor l lines (if (<= (len l) MAX-LINE-CHARS) 1 0)))
              (len lines))
          0.8)
       (not (in "Mr." (.join " " lines)))))

(defn normalize-verse [lines]
  "Strip empties, unify apostrophes."
  (setv lines (lfor l lines (clean-line l)))
  (setv lines (lfor l lines :if l l))
  (setv lines (lfor l lines (.replace l "\u2019" "'")))
  lines)

(defn verses-from-file [path]
  "Return [{'text': [lines], 'title': str, 'book': id}] for each stanza found."
  (setv body (strip-gutenberg (.read-text path)))
  (setv book (.replace (.replace (str path) "data/raw/" "") ".txt" ""))
  (setv out [])
  (setv last-title "")
  (for [blk (.split body "\n\n")]
    (setv title (heading? blk))
    (if title
        (setv last-title title)
        (do
          (setv lines (normalize-verse (.split blk "\n")))
          (when (poetic? lines)
            (.append out {"text" lines "title" last-title "book" book})))))
  out)

(defn verse-key [v]
  "Dedupe key: lowercase letters and spaces only."
  (.lower (re.sub r"[^a-z ]" "" (.join " " (get v "text")))))

(defn dedupe [verses]
  (setv seen (set))
  (setv out [])
  (for [v verses]
    (setv key (verse-key v))
    (when (and (not (in key seen)) (>= (len key) 60))
      (.add seen key)
      (.append out v)))
  out)

(defn build []
  (setv verses [])
  (for [path (sorted (.glob RAW-DIR "*.txt"))]
    (.extend verses (verses-from-file path)))
  (setv verses (dedupe verses))
  (setv payload {"verses" verses
                 "meta" {"count" (len verses)
                         "books" (lfor p (.glob RAW-DIR "*.txt") (getattr p "name"))}})
  (.write-text OUT-FILE (json.dumps payload :ensure-ascii False :indent 1))
  (print f"carols.json: {(len verses)} verses"))

(if (= __name__ "__main__")
    (build)
    None)
