;;; carol/webapp.hy
;;; FastAPI-compatible handlers. Routing is registered in api/index.py so this
;;; module stays pure Hy and the Vercel entrypoint stays obvious.

(import random [Random])
(import carol [engine])

(setv DATA (engine.load-data engine.DATA-FILE))
(setv [CHAIN BEGINNINGS] (engine.build-chain (engine.verse-lines DATA)))
(setv MASTER-RNG (Random))

(defn get-health []
  {"ok" True "lisp" "hy"})

(defn get-stats []
  (engine.stats DATA CHAIN))

(defn get-verse []
  (engine.make-round DATA CHAIN BEGINNINGS MASTER-RNG))
