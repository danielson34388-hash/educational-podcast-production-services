(define-constant err-invalid-amount (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-series-not-found (err u102))
(define-constant err-invalid-status (err u103))

(define-data-var episode-counter uint u0)

(define-map podcast-series
  { series-id: uint }
  {
    producer: principal,
    series-name: (string-ascii 60),
    total-episodes: uint,
    publish-status: (string-ascii 15),
    created-at: uint
  }
)

(define-map episode-records
  { episode-id: uint }
  {
    series-id: uint,
    title: (string-ascii 80),
    duration-minutes: uint,
    recording-date: uint,
    editing-status: (string-ascii 15),
    distributed: bool
  }
)

(define-map distribution-log
  { episode-id: uint, platform-id: uint }
  {
    platform-name: (string-ascii 40),
    published-at: uint,
    listener-count: uint
  }
)

(define-public (create-series
  (series-name (string-ascii 60)))
  (let ((series-id (var-get episode-counter)))
    (map-set podcast-series
      { series-id: series-id }
      {
        producer: tx-sender,
        series-name: series-name,
        total-episodes: u0,
        publish-status: "active",
        created-at: burn-block-height
      }
    )
    (var-set episode-counter (+ series-id u1))
    (ok series-id)
  )
)

(define-public (add-episode
  (series-id uint)
  (title (string-ascii 80))
  (duration uint)
  (recording-date uint))
  (let ((series (map-get? podcast-series { series-id: series-id }))
        (episode-id (var-get episode-counter)))
    (asserts! (is-some series) err-series-not-found)
    (asserts! (is-eq tx-sender (get producer (unwrap-panic series))) err-unauthorized)
    (asserts! (> duration u0) err-invalid-amount)
    (map-set episode-records
      { episode-id: episode-id }
      {
        series-id: series-id,
        title: title,
        duration-minutes: duration,
        recording-date: recording-date,
        editing-status: "recorded",
        distributed: false
      }
    )
    (var-set episode-counter (+ episode-id u1))
    (ok episode-id)
  )
)

(define-public (update-editing-status
  (episode-id uint)
  (new-status (string-ascii 15)))
  (let ((episode (map-get? episode-records { episode-id: episode-id }))
        (series (map-get? podcast-series { series-id: (get series-id (unwrap-panic episode)) })))
    (asserts! (is-some episode) err-series-not-found)
    (asserts! (is-some series) err-series-not-found)
    (asserts! (is-eq tx-sender (get producer (unwrap-panic series))) err-unauthorized)
    (map-set episode-records
      { episode-id: episode-id }
      (merge (unwrap-panic episode) { editing-status: new-status })
    )
    (ok true)
  )
)

(define-public (log-distribution
  (episode-id uint)
  (platform-id uint)
  (platform-name (string-ascii 40))
  (listener-count uint))
  (let ((episode (map-get? episode-records { episode-id: episode-id }))
        (series (map-get? podcast-series { series-id: (get series-id (unwrap-panic episode)) })))
    (asserts! (is-some episode) err-series-not-found)
    (asserts! (is-some series) err-series-not-found)
    (asserts! (is-eq tx-sender (get producer (unwrap-panic series))) err-unauthorized)
    (map-set distribution-log
      { episode-id: episode-id, platform-id: platform-id }
      {
        platform-name: platform-name,
        published-at: burn-block-height,
        listener-count: listener-count
      }
    )
    (map-set episode-records
      { episode-id: episode-id }
      (merge (unwrap-panic episode) { distributed: true })
    )
    (ok true)
  )
)

(define-read-only (get-series (series-id uint))
  (map-get? podcast-series { series-id: series-id })
)

(define-read-only (get-episode (episode-id uint))
  (map-get? episode-records { episode-id: episode-id })
)

(define-read-only (get-distribution
  (episode-id uint)
  (platform-id uint))
  (map-get? distribution-log { episode-id: episode-id, platform-id: platform-id })
)

(define-read-only (get-episode-counter)
  (var-get episode-counter)
)
