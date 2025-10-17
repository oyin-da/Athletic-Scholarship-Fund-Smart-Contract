;; Athletic Scholarship Fund Smart Contract
;; Manages scholarship applications, fund distribution, and athlete verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-not-approved (err u105))
(define-constant err-already-disbursed (err u106))
(define-constant err-deadline-passed (err u107))
(define-constant err-invalid-status (err u108))

;; Data Variables
(define-data-var scholarship-counter uint u0)
(define-data-var total-fund-balance uint u0)
(define-data-var min-scholarship-amount uint u1000000) ;; 1 STX in microSTX

;; Data Maps
(define-map scholarships
    uint
    {
        athlete: principal,
        sport: (string-ascii 50),
        amount: uint,
        academic-year: (string-ascii 20),
        approved: bool,
        disbursed: bool,
        application-date: uint,
        approver: (optional principal)
    }
)

(define-map athlete-profiles
    principal
    {
        name: (string-ascii 100),
        sport: (string-ascii 50),
        gpa: uint, ;; Stored as percentage (e.g., 350 = 3.50)
        verified: bool,
        total-received: uint,
        active-scholarships: uint
    }
)

(define-map fund-contributors
    principal
    {
        total-contributed: uint,
        contribution-count: uint,
        last-contribution: uint
    }
)

(define-map authorized-approvers principal bool)

;; Authorization Functions
(define-read-only (is-contract-owner)
    (is-eq tx-sender contract-owner)
)

(define-read-only (is-authorized-approver (approver principal))
    (default-to false (map-get? authorized-approvers approver))
)

(define-public (add-approver (approver principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (ok (map-set authorized-approvers approver true))
    )
)

(define-public (remove-approver (approver principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (ok (map-delete authorized-approvers approver))
    )
)

;; Athlete Profile Management
(define-public (register-athlete (name (string-ascii 100)) (sport (string-ascii 50)) (gpa uint))
    (let ((existing-profile (map-get? athlete-profiles tx-sender)))
        (asserts! (is-none existing-profile) err-already-exists)
        (ok (map-set athlete-profiles tx-sender {
            name: name,
            sport: sport,
            gpa: gpa,
            verified: false,
            total-received: u0,
            active-scholarships: u0
        }))
    )
)

(define-public (update-athlete-profile (name (string-ascii 100)) (sport (string-ascii 50)) (gpa uint))
    (let ((profile (unwrap! (map-get? athlete-profiles tx-sender) err-not-found)))
        (ok (map-set athlete-profiles tx-sender (merge profile {
            name: name,
            sport: sport,
            gpa: gpa
        })))
    )
)

(define-public (verify-athlete (athlete principal))
    (let ((profile (unwrap! (map-get? athlete-profiles athlete) err-not-found)))
        (asserts! (or (is-contract-owner) (is-authorized-approver tx-sender)) err-owner-only)
        (ok (map-set athlete-profiles athlete (merge profile { verified: true })))
    )
)

;; Fund Management
(define-public (contribute-funds (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set total-fund-balance (+ (var-get total-fund-balance) amount))
        (match (map-get? fund-contributors tx-sender)
            contributor (map-set fund-contributors tx-sender {
                total-contributed: (+ (get total-contributed contributor) amount),
                contribution-count: (+ (get contribution-count contributor) u1),
                last-contribution: block-height
            })
            (map-set fund-contributors tx-sender {
                total-contributed: amount,
                contribution-count: u1,
                last-contribution: block-height
            })
        )
        (ok true)
    )
)

(define-public (withdraw-unused-funds (amount uint))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (<= amount (var-get total-fund-balance)) err-insufficient-funds)
        (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
        (var-set total-fund-balance (- (var-get total-fund-balance) amount))
        (ok true)
    )
)

;; Scholarship Application
(define-public (apply-for-scholarship (sport (string-ascii 50)) (amount uint) (academic-year (string-ascii 20)))
    (let (
        (new-id (+ (var-get scholarship-counter) u1))
        (profile (unwrap! (map-get? athlete-profiles tx-sender) err-not-found))
    )
        (asserts! (get verified profile) err-invalid-status)
        (asserts! (>= amount (var-get min-scholarship-amount)) err-invalid-amount)
        (map-set scholarships new-id {
            athlete: tx-sender,
            sport: sport,
            amount: amount,
            academic-year: academic-year,
            approved: false,
            disbursed: false,
            application-date: block-height,
            approver: none
        })
        (var-set scholarship-counter new-id)
        (ok new-id)
    )
)

;; Scholarship Approval
(define-public (approve-scholarship (scholarship-id uint))
    (let ((scholarship (unwrap! (map-get? scholarships scholarship-id) err-not-found)))
        (asserts! (or (is-contract-owner) (is-authorized-approver tx-sender)) err-owner-only)
        (asserts! (not (get approved scholarship)) err-already-exists)
        (asserts! (>= (var-get total-fund-balance) (get amount scholarship)) err-insufficient-funds)
        (ok (map-set scholarships scholarship-id (merge scholarship {
            approved: true,
            approver: (some tx-sender)
        })))
    )
)

(define-public (reject-scholarship (scholarship-id uint))
    (let ((scholarship (unwrap! (map-get? scholarships scholarship-id) err-not-found)))
        (asserts! (or (is-contract-owner) (is-authorized-approver tx-sender)) err-owner-only)
        (asserts! (not (get disbursed scholarship)) err-already-disbursed)
        (ok (map-delete scholarships scholarship-id))
    )
)

;; Scholarship Disbursement
(define-public (disburse-scholarship (scholarship-id uint))
    (let (
        (scholarship (unwrap! (map-get? scholarships scholarship-id) err-not-found))
        (athlete (get athlete scholarship))
        (amount (get amount scholarship))
        (profile (unwrap! (map-get? athlete-profiles athlete) err-not-found))
    )
        (asserts! (or (is-contract-owner) (is-authorized-approver tx-sender)) err-owner-only)
        (asserts! (get approved scholarship) err-not-approved)
        (asserts! (not (get disbursed scholarship)) err-already-disbursed)
        (asserts! (>= (var-get total-fund-balance) amount) err-insufficient-funds)
        (try! (as-contract (stx-transfer? amount tx-sender athlete)))
        (var-set total-fund-balance (- (var-get total-fund-balance) amount))
        (map-set scholarships scholarship-id (merge scholarship { disbursed: true }))
        (map-set athlete-profiles athlete (merge profile {
            total-received: (+ (get total-received profile) amount),
            active-scholarships: (+ (get active-scholarships profile) u1)
        }))
        (ok true)
    )
)

;; Read-Only Functions
(define-read-only (get-scholarship (scholarship-id uint))
    (map-get? scholarships scholarship-id)
)

(define-read-only (get-athlete-profile (athlete principal))
    (map-get? athlete-profiles athlete)
)

(define-read-only (get-contributor-info (contributor principal))
    (map-get? fund-contributors contributor)
)

(define-read-only (get-total-fund-balance)
    (ok (var-get total-fund-balance))
)

(define-read-only (get-scholarship-counter)
    (ok (var-get scholarship-counter))
)

(define-read-only (get-min-scholarship-amount)
    (ok (var-get min-scholarship-amount))
)

(define-public (set-min-scholarship-amount (amount uint))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (ok (var-set min-scholarship-amount amount))
    )
)