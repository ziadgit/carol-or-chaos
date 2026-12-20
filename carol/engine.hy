;;; carol/engine.hy
;;; Second-order word markov chain over carol lines, plus verse generation
;;; and round assembly for the game.
;;;
;;; The chain: key = two consecutive words, value = list of words that
;;; followed them somewhere in the corpus. Ruby Quiz #74's soul, but in
;;; Lisp, and singing.

(import json random)
(import pathlib [Path])

(setv DATA-FILE (Path "data/carols.json"))
(setv LINES-PER-VERSE 4)
(setv MAX-WORDS-PER-LINE 11)
(setv MAX-REGEN-ATTEMPTS 40)

(defn load-data [path]
  "Read data/carols.json into a dict."
  (json.loads (.read-text path)))

(defn verse-lines [data]
  "All corpus lines as word lists (the chain's training rows)."
  (lfor v (.get data "verses")
        l (.get v "text")
        (.split l)))

(defn servable-verses [data]
  "Verses presentable as a round (at least three lines)."
  (lfor v (.get data "verses") :if (>= (len (.get v "text")) 3) v))

(defn add-pair [chain prev-two nxt]
  "Record that nxt followed prev-two once."
  (setv bucket (.get chain prev-two None))
  (if (is bucket None)
      (setv (get chain prev-two) [nxt])
      (.append bucket nxt))
  None)

(defn build-chain [word-lines]
  "Order-2 chain over line-internal word triples -> (chain, beginnings)."
  (setv chain {})
  (setv beginnings [])
  (for [words word-lines]
    (when (>= (len words) 3)
      (.append beginnings (cut words 0 2)))
    (for [i (range (- (len words) 2))]
      (add-pair chain (tuple [(get words i) (get words (+ i 1))])
                (get words (+ i 2)))))
  (tuple [chain beginnings]))

(defn generate-line [chain beginnings rng]
  "Walk the chain from a random corpus opening until punctuation-ish end."
  (setv words (list (get beginnings (rng.randrange 0 (len beginnings)))))
  (setv done False)
  (while (not done)
    (setv prev-two (tuple [(get words -2) (get words -1)]))
    (if (or (>= (len words) MAX-WORDS-PER-LINE)
            (is (.get chain prev-two None) None))
        (setv done True)
        (do
          (setv bucket (get chain prev-two))
          (.append words (get bucket (rng.randrange 0 (len bucket)))))))
  (.join " " words))

(defn normalize [text]
  "Loose-case, punctuation-stripped fingerprint."
  (.join " " (lfor w (.split (.lower text))
                   (.strip w ",.:;!?'\"()"))))

(defn corpus-line-fingerprints [verses]
  (lfor v verses
        l (.get v "text")
        (normalize l)))

(defn generate-fake-verse [chain beginnings known-lines rng]
  "Four chain-walked lines; regenerate unless verbatim-plagiarism-free."
  (setv candidate None)
  (setv clean False)
  (for [_ (range MAX-REGEN-ATTEMPTS)]
    (setv candidate (lfor _ (range LINES-PER-VERSE)
                          (generate-line chain beginnings rng)))
    (if (any (lfor l candidate :if (in (normalize l) known-lines) l))
        (continue)
        (do (setv clean True)
            (break))))
  (if clean
      candidate
      ;; Astronomically unlikely: every attempt plagiarized. Mutate the
      ;; offending lines rather than loop forever.
      (lfor l candidate
            (+ l (if (in (normalize l) known-lines) " oh" "")))))

(defn make-round [data chain beginnings rng]
  """One round: {'lines': [...], 'real': bool, 'title': str, 'book': str}.
  The client hides 'title'/'book' until the guess, then reveals for REAL."""
  (setv pool (servable-verses data))
  (setv known (corpus-line-fingerprints pool))
  (setv real? (< (rng.random) 0.5))
  (if real?
      (do
        (setv verse (get pool (rng.randrange 0 (len pool))))
        {"lines" (.get verse "text")
         "real" True
         "title" (.get verse "title" "")
         "book" (.get verse "book" "")})
      {"lines" (generate-fake-verse chain beginnings known rng)
       "real" False
       "title" ""
       "book" ""}))

(defn stats [data chain]
  "Corpus + chain sizes, for the about card."
  (setv verses (.get data "verses"))
  {"verses" (len verses)
   "chain_nodes" (len chain)
   "chain_edges" (sum (lfor k chain (len (get chain k))))})
