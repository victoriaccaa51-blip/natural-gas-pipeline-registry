;; title: natural_gas_pipeline_registry
;; version: 1.0.0
;; summary: Smart contract for Natural Gas Pipeline Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-data-var next-pipeline-id uint u0)
(define-data-var total-capacity uint u0)

(define-map pipelines
  { pipeline-id: uint }
  {
    name: (string-ascii 100),
    operator: principal,
    length-km: uint,
    capacity-mmcfd: uint,
    status: (string-ascii 20),
    created-at: uint,
    last-inspected: uint
  }
)

(define-map pipeline-segments
  { pipeline-id: uint, segment-id: uint }
  {
    location: (string-ascii 100),
    material: (string-ascii 50),
    diameter-inches: uint,
    pressure-psi: uint,
    installed-year: uint
  }
)

(define-map operator-pipelines
  { operator: principal }
  { count: uint }
)

(define-read-only (get-pipeline (pipeline-id uint))
  (ok (map-get? pipelines { pipeline-id: pipeline-id }))
)

(define-read-only (get-total-capacity)
  (ok (var-get total-capacity))
)

(define-read-only (get-operator-count (operator principal))
  (ok (map-get? operator-pipelines { operator: operator }))
)

(define-public (register-pipeline
  (name (string-ascii 100))
  (length-km uint)
  (capacity-mmcfd uint)
)
  (let
    (
      (new-id (var-get next-pipeline-id))
    )
    (map-set pipelines
      { pipeline-id: new-id }
      {
        name: name,
        operator: tx-sender,
        length-km: length-km,
        capacity-mmcfd: capacity-mmcfd,
        status: "active",
        created-at: burn-block-height,
        last-inspected: burn-block-height
      }
    )
    (var-set total-capacity (+ (var-get total-capacity) capacity-mmcfd))
    (var-set next-pipeline-id (+ new-id u1))
    (ok new-id)
  )
)

(define-public (add-segment
  (pipeline-id uint)
  (segment-id uint)
  (location (string-ascii 100))
  (material (string-ascii 50))
  (diameter-inches uint)
  (pressure-psi uint)
  (installed-year uint)
)
  (match (map-get? pipelines { pipeline-id: pipeline-id })
    pipeline-data
      (if (is-eq (get operator pipeline-data) tx-sender)
        (begin
          (map-set pipeline-segments
            { pipeline-id: pipeline-id, segment-id: segment-id }
            {
              location: location,
              material: material,
              diameter-inches: diameter-inches,
              pressure-psi: pressure-psi,
              installed-year: installed-year
            }
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    (err ERR-NOT-FOUND)
  )
)

(define-public (update-inspection (pipeline-id uint))
  (match (map-get? pipelines { pipeline-id: pipeline-id })
    pipeline-data
      (if (is-eq (get operator pipeline-data) tx-sender)
        (begin
          (map-set pipelines
            { pipeline-id: pipeline-id }
            (merge pipeline-data { last-inspected: burn-block-height })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    (err ERR-NOT-FOUND)
  )
)

(define-public (update-status (pipeline-id uint) (new-status (string-ascii 20)))
  (match (map-get? pipelines { pipeline-id: pipeline-id })
    pipeline-data
      (if (is-eq (get operator pipeline-data) tx-sender)
        (begin
          (map-set pipelines
            { pipeline-id: pipeline-id }
            (merge pipeline-data { status: new-status })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    (err ERR-NOT-FOUND)
  )
)
