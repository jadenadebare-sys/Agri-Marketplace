;; Agricultural Equipment Marketplace Contract
;; A decentralized peer-to-peer marketplace for renting agricultural equipment with built-in escrow, reputation management, and dispute resolution mechanisms

;; Core contract configuration
(define-constant contract-administrator tx-sender)

;; Error code definitions for operation failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-EQUIPMENT-DOES-NOT-EXIST (err u101))
(define-constant ERR-EQUIPMENT-CURRENTLY-UNAVAILABLE (err u102))
(define-constant ERR-RENTAL-RECORD-NOT-FOUND (err u103))
(define-constant ERR-ACTIVE-RENTAL-EXISTS (err u104))
(define-constant ERR-PAYMENT-AMOUNT-INSUFFICIENT (err u105))
(define-constant ERR-NO-ACTIVE-RENTAL (err u106))
(define-constant ERR-RENTAL-PERIOD-EXCEEDED (err u107))
(define-constant ERR-INVALID-RENTAL-DURATION (err u108))
(define-constant ERR-EQUIPMENT-CURRENTLY-IN-USE (err u109))
(define-constant ERR-INVALID-DEPOSIT-AMOUNT (err u110))
(define-constant ERR-DISPUTE-RECORD-EXISTS (err u111))
(define-constant ERR-UNAUTHORIZED-PARTY (err u112))
(define-constant ERR-RATING-OUT-OF-RANGE (err u113))
(define-constant ERR-EQUIPMENT-REGISTRATION-EXISTS (err u114))
(define-constant ERR-INVALID-INPUT-PROVIDED (err u115))

;; Equipment availability status codes
(define-constant status-available u0)
(define-constant status-currently-rented u1)
(define-constant status-under-maintenance u2)
(define-constant status-decommissioned u3)

;; Rental transaction status codes
(define-constant rental-status-active u0)
(define-constant rental-status-completed u1)
(define-constant rental-status-overdue u2)
(define-constant rental-status-cancelled u3)

;; Equipment registry storage mapping
(define-map equipment-registry
    { equipment-identifier: uint }
    {
        equipment-owner: principal,
        equipment-name: (string-ascii 100),
        equipment-description: (string-ascii 500),
        equipment-category: (string-ascii 50),
        rental-price-per-day: uint,
        security-deposit-amount: uint,
        current-availability-status: uint,
        equipment-location: (string-ascii 200),
        average-rating-score: uint,
        completed-rental-count: uint,
        registration-block-height: uint
    }
)

;; Rental transaction records storage
(define-map rental-agreements
    { rental-transaction-id: uint }
    {
        rented-equipment-id: uint,
        equipment-renter: principal,
        equipment-owner: principal,
        rental-start-block: uint,
        rental-end-block: uint,
        agreed-daily-rate: uint,
        total-rental-cost: uint,
        deposited-security-amount: uint,
        rental-transaction-status: uint,
        agreement-created-block: uint,
        equipment-returned-block: (optional uint)
    }
)

;; User profile and reputation tracking
(define-map marketplace-user-profiles
    { user-address: principal }
    {
        user-reputation-score: uint,
        total-rental-transactions: uint,
        successful-transaction-count: uint,
        profile-created-block: uint,
        verification-status: bool
    }
)

;; Equipment feedback and ratings storage
(define-map equipment-rating-reviews
    { reviewed-equipment-id: uint, reviewing-renter: principal }
    {
        provided-rating: uint,
        review-comment: (string-ascii 500),
        review-submitted-block: uint
    }
)

;; Dispute resolution records
(define-map platform-disputes
    { dispute-case-id: uint }
    {
        disputed-rental-id: uint,
        dispute-initiator: principal,
        dispute-defendant: principal,
        dispute-reason-description: (string-ascii 500),
        dispute-resolution-status: uint,
        dispute-filed-block: uint,
        dispute-resolved-block: (optional uint)
    }
)

;; Platform configuration variables
(define-data-var equipment-id-counter uint u1)
(define-data-var rental-id-counter uint u1)
(define-data-var dispute-id-counter uint u1)
(define-data-var service-fee-percentage uint u5)
(define-data-var min-allowed-rental-duration uint u1)
(define-data-var max-allowed-rental-duration uint u365)

;; Administrative permission verification
(define-private (verify-contract-administrator)
    (is-eq tx-sender contract-administrator)
)

;; Calculate total rental payment based on daily rate and duration
(define-private (compute-total-rental-payment (daily-rate uint) (number-of-days uint))
    (* daily-rate number-of-days)
)

;; Calculate platform service fee from total cost
(define-private (compute-platform-service-fee (total-payment-amount uint))
    (/ (* total-payment-amount (var-get service-fee-percentage)) u100)
)

;; Validate rental duration within acceptable range
(define-private (validate-rental-duration (requested-days uint))
    (and 
        (>= requested-days (var-get min-allowed-rental-duration))
        (<= requested-days (var-get max-allowed-rental-duration))
    )
)

;; Return minimum of two unsigned integers
(define-private (get-minimum-value (first-value uint) (second-value uint))
    (if (<= first-value second-value) first-value second-value)
)

;; Return maximum of two unsigned integers
(define-private (get-maximum-value (first-value uint) (second-value uint))
    (if (>= first-value second-value) first-value second-value)
)

;; Update user reputation based on transaction outcome
(define-private (adjust-user-reputation-score (user-address principal) (transaction-successful bool))
    (let ((existing-profile (default-to 
                    { user-reputation-score: u100, total-rental-transactions: u0, successful-transaction-count: u0, profile-created-block: stacks-block-height, verification-status: false }
                    (map-get? marketplace-user-profiles { user-address: user-address }))))
        (map-set marketplace-user-profiles
            { user-address: user-address }
            (merge existing-profile {
                total-rental-transactions: (+ (get total-rental-transactions existing-profile) u1),
                successful-transaction-count: (if transaction-successful 
                    (+ (get successful-transaction-count existing-profile) u1) 
                    (get successful-transaction-count existing-profile)),
                user-reputation-score: (if transaction-successful 
                    (get-minimum-value u1000 (+ (get user-reputation-score existing-profile) u10))
                    (get-maximum-value u0 (- (get user-reputation-score existing-profile) u5)))
            })
        )
    )
)

;; Validate non-empty string input
(define-private (validate-string-not-empty (input-string (string-ascii 500)))
    (> (len input-string) u0)
)

;; Validate equipment identifier exists in registry
(define-private (validate-equipment-identifier (equipment-id uint))
    (and (> equipment-id u0) (< equipment-id (var-get equipment-id-counter)))
)

;; Validate rental identifier exists in records
(define-private (validate-rental-identifier (rental-id uint))
    (and (> rental-id u0) (< rental-id (var-get rental-id-counter)))
)

;; Validate dispute identifier exists in records
(define-private (validate-dispute-identifier (dispute-id uint))
    (and (> dispute-id u0) (< dispute-id (var-get dispute-id-counter)))
)

;; Validate equipment status code
(define-private (validate-status-code (status-code uint))
    (<= status-code status-decommissioned)
)

;; Validate rating within acceptable range
(define-private (validate-rating-value (rating-value uint))
    (and (>= rating-value u1) (<= rating-value u5))
)

;; Validate monetary rate within reasonable limits
(define-private (validate-monetary-rate (rate-amount uint))
    (and (> rate-amount u0) (< rate-amount u1000000000))
)

;; Validate principal address is legitimate
(define-private (validate-principal-address (user-principal principal))
    (and (not (is-eq user-principal (as-contract tx-sender))) 
         (not (is-eq user-principal 'SP000000000000000000002Q6VF78)))
)

;; Sanitize equipment name input
(define-private (sanitize-equipment-name (input-name (string-ascii 100)))
    (if (> (len input-name) u0) input-name "")
)

;; Sanitize description text input
(define-private (sanitize-description-text (input-description (string-ascii 500)))
    (if (> (len input-description) u0) input-description "")
)

;; Sanitize category label input
(define-private (sanitize-category-label (input-category (string-ascii 50)))
    (if (> (len input-category) u0) input-category "")
)

;; Sanitize location information input
(define-private (sanitize-location-info (input-location (string-ascii 200)))
    (if (> (len input-location) u0) input-location "")
)

;; Sanitize review comment input
(define-private (sanitize-review-comment (input-comment (string-ascii 500)))
    (if (> (len input-comment) u0) input-comment "")
)

;; Sanitize dispute reason input
(define-private (sanitize-dispute-reason (input-reason (string-ascii 500)))
    (if (> (len input-reason) u0) input-reason "")
)

;; Register new equipment listing in marketplace
(define-public (list-equipment-for-rent (equipment-name (string-ascii 100)) (equipment-description (string-ascii 500)) 
                                  (category-type (string-ascii 50)) (price-per-day uint) 
                                  (required-deposit uint) (equipment-location (string-ascii 200)))
    (let ((new-equipment-id (var-get equipment-id-counter))
          (cleaned-name (sanitize-equipment-name equipment-name))
          (cleaned-description (sanitize-description-text equipment-description))
          (cleaned-category (sanitize-category-label category-type))
          (cleaned-location (sanitize-location-info equipment-location)))
        
        (asserts! (validate-string-not-empty equipment-name) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-string-not-empty equipment-description) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-string-not-empty category-type) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-string-not-empty equipment-location) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-monetary-rate price-per-day) ERR-INVALID-DEPOSIT-AMOUNT)
        (asserts! (validate-monetary-rate required-deposit) ERR-INVALID-DEPOSIT-AMOUNT)
        (asserts! (is-none (map-get? equipment-registry { equipment-identifier: new-equipment-id })) ERR-EQUIPMENT-REGISTRATION-EXISTS)
        
        (map-set equipment-registry
            { equipment-identifier: new-equipment-id }
            {
                equipment-owner: tx-sender,
                equipment-name: cleaned-name,
                equipment-description: cleaned-description,
                equipment-category: cleaned-category,
                rental-price-per-day: price-per-day,
                security-deposit-amount: required-deposit,
                current-availability-status: status-available,
                equipment-location: cleaned-location,
                average-rating-score: u0,
                completed-rental-count: u0,
                registration-block-height: stacks-block-height
            }
        )
        
        (var-set equipment-id-counter (+ new-equipment-id u1))
        (ok new-equipment-id)
    )
)

;; Modify equipment availability status
(define-public (modify-equipment-availability (equipment-id uint) (updated-status uint))
    (let ((equipment-record (unwrap! (map-get? equipment-registry { equipment-identifier: equipment-id }) ERR-EQUIPMENT-DOES-NOT-EXIST)))
        (asserts! (validate-equipment-identifier equipment-id) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-status-code updated-status) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (is-eq (get equipment-owner equipment-record) tx-sender) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set equipment-registry
            { equipment-identifier: equipment-id }
            (merge equipment-record { current-availability-status: updated-status })
        )
        (ok true)
    )
)

;; Update equipment pricing information
(define-public (adjust-equipment-pricing (equipment-id uint) (updated-daily-rate uint) (updated-deposit uint))
    (let ((equipment-record (unwrap! (map-get? equipment-registry { equipment-identifier: equipment-id }) ERR-EQUIPMENT-DOES-NOT-EXIST)))
        (asserts! (validate-equipment-identifier equipment-id) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-monetary-rate updated-daily-rate) ERR-INVALID-DEPOSIT-AMOUNT)
        (asserts! (validate-monetary-rate updated-deposit) ERR-INVALID-DEPOSIT-AMOUNT)
        (asserts! (is-eq (get equipment-owner equipment-record) tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get current-availability-status equipment-record) status-available) ERR-EQUIPMENT-CURRENTLY-IN-USE)
        
        (map-set equipment-registry
            { equipment-identifier: equipment-id }
            (merge equipment-record { 
                rental-price-per-day: updated-daily-rate,
                security-deposit-amount: updated-deposit
            })
        )
        (ok true)
    )
)

;; Initiate new rental agreement for equipment
(define-public (initiate-equipment-rental (equipment-id uint) (duration-in-days uint))
    (let ((equipment-record (unwrap! (map-get? equipment-registry { equipment-identifier: equipment-id }) ERR-EQUIPMENT-DOES-NOT-EXIST))
          (new-rental-id (var-get rental-id-counter))
          (calculated-total-cost (compute-total-rental-payment (get rental-price-per-day equipment-record) duration-in-days))
          (calculated-platform-fee (compute-platform-service-fee calculated-total-cost))
          (owner-net-payment (- calculated-total-cost calculated-platform-fee)))
        
        (asserts! (validate-equipment-identifier equipment-id) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-rental-duration duration-in-days) ERR-INVALID-RENTAL-DURATION)
        (asserts! (is-eq (get current-availability-status equipment-record) status-available) ERR-EQUIPMENT-CURRENTLY-UNAVAILABLE)
        (asserts! (not (is-eq tx-sender (get equipment-owner equipment-record))) ERR-UNAUTHORIZED-ACCESS)
        
        (try! (stx-transfer? (get security-deposit-amount equipment-record) tx-sender (as-contract tx-sender)))
        (try! (stx-transfer? calculated-total-cost tx-sender (get equipment-owner equipment-record)))
        
        (map-set equipment-registry
            { equipment-identifier: equipment-id }
            (merge equipment-record { 
                current-availability-status: status-currently-rented,
                completed-rental-count: (+ (get completed-rental-count equipment-record) u1)
            })
        )
        
        (map-set rental-agreements
            { rental-transaction-id: new-rental-id }
            {
                rented-equipment-id: equipment-id,
                equipment-renter: tx-sender,
                equipment-owner: (get equipment-owner equipment-record),
                rental-start-block: stacks-block-height,
                rental-end-block: (+ stacks-block-height (* duration-in-days u144)),
                agreed-daily-rate: (get rental-price-per-day equipment-record),
                total-rental-cost: calculated-total-cost,
                deposited-security-amount: (get security-deposit-amount equipment-record),
                rental-transaction-status: rental-status-active,
                agreement-created-block: stacks-block-height,
                equipment-returned-block: none
            }
        )
        
        (var-set rental-id-counter (+ new-rental-id u1))
        (ok new-rental-id)
    )
)

;; Complete rental and return equipment to owner
(define-public (complete-equipment-return (rental-id uint))
    (let ((rental-record (unwrap! (map-get? rental-agreements { rental-transaction-id: rental-id }) ERR-RENTAL-RECORD-NOT-FOUND))
          (equipment-record (unwrap! (map-get? equipment-registry { equipment-identifier: (get rented-equipment-id rental-record) }) ERR-EQUIPMENT-DOES-NOT-EXIST)))
        
        (asserts! (validate-rental-identifier rental-id) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (is-eq (get equipment-renter rental-record) tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get rental-transaction-status rental-record) rental-status-active) ERR-NO-ACTIVE-RENTAL)
        
        (try! (as-contract (stx-transfer? (get deposited-security-amount rental-record) tx-sender (get equipment-renter rental-record))))
        
        (map-set rental-agreements
            { rental-transaction-id: rental-id }
            (merge rental-record { 
                rental-transaction-status: rental-status-completed,
                equipment-returned-block: (some stacks-block-height)
            })
        )
        
        (map-set equipment-registry
            { equipment-identifier: (get rented-equipment-id rental-record) }
            (merge equipment-record { current-availability-status: status-available })
        )
        
        (adjust-user-reputation-score tx-sender true)
        (adjust-user-reputation-score (get equipment-owner rental-record) true)
        
        (ok true)
    )
)

;; Extend active rental period with additional payment
(define-public (prolong-rental-period (rental-id uint) (extra-days uint))
    (let ((rental-record (unwrap! (map-get? rental-agreements { rental-transaction-id: rental-id }) ERR-RENTAL-RECORD-NOT-FOUND))
          (extension-payment (compute-total-rental-payment (get agreed-daily-rate rental-record) extra-days)))
        
        (asserts! (validate-rental-identifier rental-id) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-rental-duration extra-days) ERR-INVALID-RENTAL-DURATION)
        (asserts! (is-eq (get equipment-renter rental-record) tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get rental-transaction-status rental-record) rental-status-active) ERR-NO-ACTIVE-RENTAL)
        
        (try! (stx-transfer? extension-payment tx-sender (get equipment-owner rental-record)))
        
        (map-set rental-agreements
            { rental-transaction-id: rental-id }
            (merge rental-record { 
                rental-end-block: (+ (get rental-end-block rental-record) (* extra-days u144)),
                total-rental-cost: (+ (get total-rental-cost rental-record) extension-payment)
            })
        )
        
        (ok true)
    )
)

;; Submit rating and review for rented equipment
(define-public (post-equipment-review (equipment-id uint) (star-rating uint) (review-text (string-ascii 500)))
    (let ((equipment-record (unwrap! (map-get? equipment-registry { equipment-identifier: equipment-id }) ERR-EQUIPMENT-DOES-NOT-EXIST))
          (cleaned-review (sanitize-review-comment review-text)))
        
        (asserts! (validate-equipment-identifier equipment-id) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-rating-value star-rating) ERR-RATING-OUT-OF-RANGE)
        (asserts! (validate-string-not-empty review-text) ERR-INVALID-INPUT-PROVIDED)
        
        (map-set equipment-rating-reviews
            { reviewed-equipment-id: equipment-id, reviewing-renter: tx-sender }
            {
                provided-rating: star-rating,
                review-comment: cleaned-review,
                review-submitted-block: stacks-block-height
            }
        )
        
        (let ((current-avg-rating (get average-rating-score equipment-record))
              (total-rentals (get completed-rental-count equipment-record))
              (recalculated-average (if (is-eq total-rentals u0) 
                           star-rating 
                           (/ (+ (* current-avg-rating total-rentals) star-rating) (+ total-rentals u1)))))
            (map-set equipment-registry
                { equipment-identifier: equipment-id }
                (merge equipment-record { average-rating-score: recalculated-average })
            )
        )
        
        (ok true)
    )
)

;; File dispute regarding rental transaction
(define-public (file-rental-dispute (rental-id uint) (dispute-description (string-ascii 500)))
    (let ((rental-record (unwrap! (map-get? rental-agreements { rental-transaction-id: rental-id }) ERR-RENTAL-RECORD-NOT-FOUND))
          (new-dispute-id (var-get dispute-id-counter))
          (cleaned-description (sanitize-dispute-reason dispute-description)))
        
        (asserts! (validate-rental-identifier rental-id) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (validate-string-not-empty dispute-description) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (or (is-eq tx-sender (get equipment-renter rental-record)) (is-eq tx-sender (get equipment-owner rental-record))) ERR-UNAUTHORIZED-PARTY)
        (asserts! (is-none (map-get? platform-disputes { dispute-case-id: new-dispute-id })) ERR-DISPUTE-RECORD-EXISTS)
        
        (map-set platform-disputes
            { dispute-case-id: new-dispute-id }
            {
                disputed-rental-id: rental-id,
                dispute-initiator: tx-sender,
                dispute-defendant: (if (is-eq tx-sender (get equipment-renter rental-record)) (get equipment-owner rental-record) (get equipment-renter rental-record)),
                dispute-reason-description: cleaned-description,
                dispute-resolution-status: u0,
                dispute-filed-block: stacks-block-height,
                dispute-resolved-block: none
            }
        )
        
        (var-set dispute-id-counter (+ new-dispute-id u1))
        (ok new-dispute-id)
    )
)

;; Resolve dispute with administrative decision
(define-public (adjudicate-dispute (dispute-id uint) (rule-for-complainant bool))
    (let ((dispute-record (unwrap! (map-get? platform-disputes { dispute-case-id: dispute-id }) ERR-RENTAL-RECORD-NOT-FOUND)))
        
        (asserts! (validate-dispute-identifier dispute-id) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (verify-contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set platform-disputes
            { dispute-case-id: dispute-id }
            (merge dispute-record { 
                dispute-resolution-status: (if rule-for-complainant u1 u2),
                dispute-resolved-block: (some stacks-block-height)
            })
        )
        
        (ok true)
    )
)

;; Configure platform commission rate
(define-public (configure-service-fee (new-fee-percentage uint))
    (begin
        (asserts! (verify-contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (<= new-fee-percentage u20) ERR-UNAUTHORIZED-ACCESS)
        (var-set service-fee-percentage new-fee-percentage)
        (ok true)
    )
)

;; Grant verification status to user account
(define-public (grant-user-verification (user-address principal))
    (let ((user-profile (default-to 
                    { user-reputation-score: u100, total-rental-transactions: u0, successful-transaction-count: u0, profile-created-block: stacks-block-height, verification-status: false }
                    (map-get? marketplace-user-profiles { user-address: user-address }))))
        (asserts! (validate-principal-address user-address) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (verify-contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set marketplace-user-profiles
            { user-address: user-address }
            (merge user-profile { verification-status: true })
        )
        (ok true)
    )
)

;; Retrieve equipment listing details
(define-read-only (fetch-equipment-details (equipment-id uint))
    (map-get? equipment-registry { equipment-identifier: equipment-id })
)

;; Retrieve rental transaction details
(define-read-only (fetch-rental-details (rental-id uint))
    (map-get? rental-agreements { rental-transaction-id: rental-id })
)

;; Retrieve user profile information
(define-read-only (fetch-user-profile (user-address principal))
    (map-get? marketplace-user-profiles { user-address: user-address })
)

;; Retrieve equipment review details
(define-read-only (fetch-equipment-review (equipment-id uint) (renter-address principal))
    (map-get? equipment-rating-reviews { reviewed-equipment-id: equipment-id, reviewing-renter: renter-address })
)

;; Retrieve dispute case details
(define-read-only (fetch-dispute-details (dispute-id uint))
    (map-get? platform-disputes { dispute-case-id: dispute-id })
)

;; Retrieve current platform fee percentage
(define-read-only (fetch-platform-fee-rate)
    (var-get service-fee-percentage)
)

;; Retrieve marketplace statistics summary
(define-read-only (fetch-marketplace-statistics)
    {
        total-equipment-listings: (var-get equipment-id-counter),
        total-rental-transactions: (var-get rental-id-counter),
        total-dispute-cases: (var-get dispute-id-counter),
        current-platform-fee: (var-get service-fee-percentage)
    }
)

;; Emergency cancellation of active rental
(define-public (emergency-cancel-rental (rental-id uint))
    (let ((rental-record (unwrap! (map-get? rental-agreements { rental-transaction-id: rental-id }) ERR-RENTAL-RECORD-NOT-FOUND)))
        (asserts! (validate-rental-identifier rental-id) ERR-INVALID-INPUT-PROVIDED)
        (asserts! (verify-contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set rental-agreements
            { rental-transaction-id: rental-id }
            (merge rental-record { rental-transaction-status: rental-status-cancelled })
        )
        
        (try! (as-contract (stx-transfer? (get deposited-security-amount rental-record) tx-sender (get equipment-renter rental-record))))
        
        (ok true)
    )
)