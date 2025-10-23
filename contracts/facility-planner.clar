;; Warehouse Facility Planning Platform
;; Layout optimization, equipment selection, flow analysis, implementation tracking

(define-map facilities
  { facility-id: uint }
  {
    owner: principal,
    facility-name: (string-ascii 100),
    total-area: uint,
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-map layout-designs
  { facility-id: uint, design-id: uint }
  {
    design-name: (string-ascii 100),
    storage-zones: uint,
    loading-docks: uint,
    efficiency-score: uint,
    designed-by: principal,
    designed-at: uint
  }
)

(define-map equipment-selections
  { facility-id: uint, equipment-id: uint }
  {
    equipment-type: (string-ascii 50),
    quantity: uint,
    cost: uint,
    specifications: (string-utf8 200)
  }
)

(define-map flow-analyses
  { facility-id: uint, analysis-id: uint }
  {
    throughput-capacity: uint,
    bottleneck-areas: (string-utf8 200),
    optimization-recommendations: (string-utf8 300),
    analyzed-at: uint
  }
)

(define-map facility-counters
  { facility-id: uint }
  { design-count: uint, equipment-count: uint, analysis-count: uint }
)

(define-data-var facility-nonce uint u0)

(define-constant err-not-authorized (err u100))
(define-constant err-not-found (err u101))

(define-public (register-facility
  (facility-name (string-ascii 100))
  (total-area uint))
  (let
    (
      (new-facility-id (+ (var-get facility-nonce) u1))
    )
    (map-set facilities
      { facility-id: new-facility-id }
      {
        owner: tx-sender,
        facility-name: facility-name,
        total-area: total-area,
        status: "planning",
        created-at: stacks-block-height
      }
    )
    (map-set facility-counters
      { facility-id: new-facility-id }
      { design-count: u0, equipment-count: u0, analysis-count: u0 }
    )
    (var-set facility-nonce new-facility-id)
    (ok new-facility-id)
  )
)

(define-public (create-layout-design
  (facility-id uint)
  (design-name (string-ascii 100))
  (storage-zones uint)
  (loading-docks uint)
  (efficiency-score uint))
  (let
    (
      (facility (unwrap! (map-get? facilities { facility-id: facility-id }) err-not-found))
      (counters (unwrap! (map-get? facility-counters { facility-id: facility-id }) err-not-found))
      (new-design-id (+ (get design-count counters) u1))
    )
    (map-set layout-designs
      { facility-id: facility-id, design-id: new-design-id }
      {
        design-name: design-name,
        storage-zones: storage-zones,
        loading-docks: loading-docks,
        efficiency-score: efficiency-score,
        designed-by: tx-sender,
        designed-at: stacks-block-height
      }
    )
    (map-set facility-counters
      { facility-id: facility-id }
      (merge counters { design-count: new-design-id })
    )
    (ok new-design-id)
  )
)

(define-public (select-equipment
  (facility-id uint)
  (equipment-type (string-ascii 50))
  (quantity uint)
  (cost uint)
  (specifications (string-utf8 200)))
  (let
    (
      (facility (unwrap! (map-get? facilities { facility-id: facility-id }) err-not-found))
      (counters (unwrap! (map-get? facility-counters { facility-id: facility-id }) err-not-found))
      (new-equipment-id (+ (get equipment-count counters) u1))
    )
    (asserts! (is-eq tx-sender (get owner facility)) err-not-authorized)
    (map-set equipment-selections
      { facility-id: facility-id, equipment-id: new-equipment-id }
      {
        equipment-type: equipment-type,
        quantity: quantity,
        cost: cost,
        specifications: specifications
      }
    )
    (map-set facility-counters
      { facility-id: facility-id }
      (merge counters { equipment-count: new-equipment-id })
    )
    (ok new-equipment-id)
  )
)

(define-public (perform-flow-analysis
  (facility-id uint)
  (throughput-capacity uint)
  (bottleneck-areas (string-utf8 200))
  (optimization-recommendations (string-utf8 300)))
  (let
    (
      (facility (unwrap! (map-get? facilities { facility-id: facility-id }) err-not-found))
      (counters (unwrap! (map-get? facility-counters { facility-id: facility-id }) err-not-found))
      (new-analysis-id (+ (get analysis-count counters) u1))
    )
    (map-set flow-analyses
      { facility-id: facility-id, analysis-id: new-analysis-id }
      {
        throughput-capacity: throughput-capacity,
        bottleneck-areas: bottleneck-areas,
        optimization-recommendations: optimization-recommendations,
        analyzed-at: stacks-block-height
      }
    )
    (map-set facility-counters
      { facility-id: facility-id }
      (merge counters { analysis-count: new-analysis-id })
    )
    (ok new-analysis-id)
  )
)

(define-public (update-facility-status
  (facility-id uint)
  (new-status (string-ascii 20)))
  (let
    (
      (facility (unwrap! (map-get? facilities { facility-id: facility-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner facility)) err-not-authorized)
    (map-set facilities
      { facility-id: facility-id }
      (merge facility { status: new-status })
    )
    (ok true)
  )
)

(define-read-only (get-facility (facility-id uint))
  (map-get? facilities { facility-id: facility-id })
)

(define-read-only (get-layout-design (facility-id uint) (design-id uint))
  (map-get? layout-designs { facility-id: facility-id, design-id: design-id })
)

(define-read-only (get-equipment-selection (facility-id uint) (equipment-id uint))
  (map-get? equipment-selections { facility-id: facility-id, equipment-id: equipment-id })
)

(define-read-only (get-flow-analysis (facility-id uint) (analysis-id uint))
  (map-get? flow-analyses { facility-id: facility-id, analysis-id: analysis-id })
)

(define-read-only (get-facility-counters (facility-id uint))
  (map-get? facility-counters { facility-id: facility-id })
)

(define-read-only (get-total-facilities)
  (ok (var-get facility-nonce))
)

