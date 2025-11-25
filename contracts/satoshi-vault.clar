;; SatoshiVault Protocol - Security Enhanced Version
;;
;; Summary: Revolutionary cross-chain collateralized lending ecosystem 
;; powering the next generation of Bitcoin-native DeFi solutions
;;
;; Description: SatoshiVault represents a paradigm shift in decentralized 
;; finance, offering institutional-grade lending infrastructure built on 
;; Bitcoin's security through Stacks. Our protocol enables seamless 
;; collateral management, dynamic interest rate optimization, and 
;; trustless liquidation mechanisms, creating a robust foundation for 
;; Bitcoin holders to unlock liquidity without sacrificing custody. 
;; Designed with advanced risk management and governance frameworks, 
;; SatoshiVault bridges traditional finance principles with cutting-edge 
;; blockchain technology to deliver unparalleled lending experiences.

;; PROTOCOL CONSTANTS

;; Core Protocol Parameters
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-COLLATERAL-RATIO u150) ;; 150% minimum collateral requirement
(define-constant LIQUIDATION-THRESHOLD u130) ;; 130% automatic liquidation trigger
(define-constant LIQUIDATION-PENALTY u10) ;; 10% liquidation fee structure
(define-constant PRICE-VALIDITY-PERIOD u3600) ;; 1 hour oracle price freshness window
(define-constant MAX-FEE-PERCENTAGE u10) ;; 10% maximum protocol fee ceiling
(define-constant MIN-BTC-PRICE u100000) ;; $1,000 minimum BTC price (in cents)
(define-constant MAX-BTC-PRICE u2000000000) ;; $20M maximum BTC price (in cents)
(define-constant MAX-COLLATERAL-AMOUNT u1000000000000) ;; Maximum individual collateral deposit
(define-constant MAX-BORROW-AMOUNT u100000000000) ;; Maximum individual borrow amount

;; ERROR HANDLING SYSTEM

(define-constant ERR-NOT-AUTHORIZED (err u100)) ;; Unauthorized access attempt
(define-constant ERR-INSUFFICIENT-BALANCE (err u101)) ;; Insufficient account balance
(define-constant ERR-INVALID-AMOUNT (err u102)) ;; Invalid transaction amount
(define-constant ERR-BELOW-MIN-COLLATERAL (err u103)) ;; Collateral ratio violation
(define-constant ERR-LOAN-NOT-FOUND (err u104)) ;; Non-existent loan reference
(define-constant ERR-LOAN-EXISTS (err u105)) ;; Duplicate loan creation attempt
(define-constant ERR-INVALID-LIQUIDATION (err u106)) ;; Premature liquidation attempt
(define-constant ERR-PRICE-EXPIRED (err u107)) ;; Stale oracle price data
(define-constant ERR-ZERO-AMOUNT (err u108)) ;; Zero value transaction
(define-constant ERR-EXCEED-MAX-FEE (err u109)) ;; Fee exceeds maximum threshold
(define-constant ERR-PRICE-OUT-OF-RANGE (err u110)) ;; Price data outside acceptable bounds
(define-constant ERR-AMOUNT-OVERFLOW (err u111)) ;; Amount causes arithmetic overflow
(define-constant ERR-EXCEEDS-MAX-COLLATERAL (err u112)) ;; Collateral amount too large
(define-constant ERR-EXCEEDS-MAX-BORROW (err u113)) ;; Borrow amount too large

;; PROTOCOL STATE VARIABLES

;; Global Protocol Configuration
(define-data-var protocol-paused bool false) ;; Emergency pause mechanism
(define-data-var total-loans uint u0) ;; Aggregate loan volume
(define-data-var total-collateral uint u0) ;; Total collateral locked
(define-data-var protocol-fee-percentage uint u1) ;; Dynamic fee structure (1% default)

;; Oracle Price Management
(define-data-var btc-price-in-cents uint u0) ;; Current BTC price (cents)
(define-data-var last-price-update uint u0) ;; Last oracle update timestamp

;; DATA STRUCTURE DEFINITIONS

;; Comprehensive Loan Record Structure
(define-map loans
  { user: principal }
  {
    collateral-amount: uint, ;; Total collateral deposited
    borrowed-amount: uint, ;; Outstanding loan balance
    last-update: uint, ;; Last interaction timestamp
    interest-rate: uint, ;; Individual interest rate
  }
)

;; User Balance Tracking Maps
(define-map collateral-balances
  { user: principal }
  uint
) ;; Individual collateral holdings
(define-map borrow-balances
  { user: principal }
  uint
) ;; Individual borrowed amounts

;; INTERNAL UTILITY FUNCTIONS

;; Enhanced Amount Validation with Overflow Protection
(define-private (validate-amount (amount uint))
  (begin
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    (asserts! (<= amount MAX-COLLATERAL-AMOUNT) ERR-AMOUNT-OVERFLOW)
    (ok true)
  )
)

;; Validate Borrow Amount
(define-private (validate-borrow-amount (amount uint))
  (begin
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    (asserts! (<= amount MAX-BORROW-AMOUNT) ERR-EXCEEDS-MAX-BORROW)
    (ok true)
  )
)

;; Enhanced Price Validation
(define-private (validate-price (price uint))
  (begin
    (asserts! (> price u0) ERR-ZERO-AMOUNT)
    (asserts! (>= price MIN-BTC-PRICE) ERR-PRICE-OUT-OF-RANGE)
    (asserts! (<= price MAX-BTC-PRICE) ERR-PRICE-OUT-OF-RANGE)
    (ok true)
  )
)

;; Safe Addition with Overflow Check
(define-private (safe-add
    (a uint)
    (b uint)
  )
  (let ((result (+ a b)))
    (asserts! (>= result a) ERR-AMOUNT-OVERFLOW)
    (asserts! (>= result b) ERR-AMOUNT-OVERFLOW)
    (ok result)
  )
)

;; Safe Multiplication with Overflow Check
(define-private (safe-multiply
    (a uint)
    (b uint)
  )
  (if (is-eq a u0)
    (ok u0)
    (let ((result (* a b)))
      (asserts! (is-eq (/ result a) b) ERR-AMOUNT-OVERFLOW)
      (ok result)
    )
  )
)

;; Administrative Authorization Check
(define-private (check-authorization)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok true)
  )
)

;; Protocol Status Verification
(define-private (check-protocol-active)
  (begin
    (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
    (ok true)
  )
)

;; PUBLIC READ-ONLY INTERFACE

;; Retrieve Complete Loan Information
(define-read-only (get-loan (user principal))
  (map-get? loans { user: user })
)

;; Get User Collateral Balance
(define-read-only (get-collateral-balance (user principal))
  (default-to u0 (map-get? collateral-balances { user: user }))
)

;; Get User Borrowed Balance
(define-read-only (get-borrow-balance (user principal))
  (default-to u0 (map-get? borrow-balances { user: user }))
)

;; Calculate Real-time Collateral Ratio with Safe Math
(define-read-only (get-current-collateral-ratio (user principal))
  (let ((loan (get-loan user)))
    (match loan
      loan-data (let (
          (collateral-amount (get collateral-amount loan-data))
          (borrowed-amount (get borrowed-amount loan-data))
          (btc-price (var-get btc-price-in-cents))
        )
        (if (is-eq borrowed-amount u0)
          (ok u0)
          (match (safe-multiply collateral-amount btc-price)
            collateral-value-result (match (safe-multiply borrowed-amount u100)
              borrowed-value-result (match (safe-multiply collateral-value-result u100)
                final-collateral-result (ok (/ final-collateral-result borrowed-value-result))
                err-overflow
                ERR-AMOUNT-OVERFLOW
              )
              err-overflow
              ERR-AMOUNT-OVERFLOW
            )
            err-overflow
            ERR-AMOUNT-OVERFLOW
          )
        )
      )
      (err u0)
    )
  )
)

;; Oracle Price Freshness Validator
(define-read-only (is-price-valid)
  (< (- stacks-block-height (var-get last-price-update)) PRICE-VALIDITY-PERIOD)
)

;; Protocol Analytics Dashboard
(define-read-only (get-protocol-stats)
  {
    total-loans: (var-get total-loans),
    total-collateral: (var-get total-collateral),
    current-fee: (var-get protocol-fee-percentage),
    is-paused: (var-get protocol-paused),
    current-btc-price: (var-get btc-price-in-cents),
    price-last-updated: (var-get last-price-update),
  }
)

;; ORACLE PRICE MANAGEMENT

;; Update BTC Price Feed with Enhanced Validation
(define-public (update-btc-price (new-price-in-cents uint))
  (begin
    (try! (check-authorization))
    (try! (validate-price new-price-in-cents))
    (var-set btc-price-in-cents new-price-in-cents)
    (var-set last-price-update stacks-block-height)
    (ok true)
  )
)

;; CORE LENDING OPERATIONS

;; Deposit Collateral Assets with Enhanced Validation
(define-public (deposit-collateral (amount uint))
  (begin
    (try! (check-protocol-active))
    (try! (validate-amount amount))

    (let ((current-collateral (get-collateral-balance tx-sender)))
      ;; Check that adding amount won't exceed maximum
      (asserts! (<= amount MAX-COLLATERAL-AMOUNT) ERR-EXCEEDS-MAX-COLLATERAL)
      (let ((new-balance (try! (safe-add current-collateral amount))))
        (asserts! (<= new-balance MAX-COLLATERAL-AMOUNT)
          ERR-EXCEEDS-MAX-COLLATERAL
        )

        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        (map-set collateral-balances { user: tx-sender } new-balance)

        (let ((new-total-collateral (try! (safe-add (var-get total-collateral) amount))))
          (var-set total-collateral new-total-collateral)
          (ok true)
        )
      )
    )
  )
)

;; Execute Collateralized Borrowing with Enhanced Safety
(define-public (borrow (amount uint))
  (begin
    (try! (check-protocol-active))
    (try! (validate-borrow-amount amount))

    (let (
        (current-collateral (get-collateral-balance tx-sender))
        (current-loan (get-loan tx-sender))
        (btc-price (var-get btc-price-in-cents))
      )
      (asserts! (is-price-valid) ERR-PRICE-EXPIRED)
      (asserts! (is-none current-loan) ERR-LOAN-EXISTS)

      ;; Safe collateral value calculation
      (let ((collateral-value (try! (safe-multiply current-collateral btc-price))))
        (let ((required-collateral (try! (safe-multiply amount MIN-COLLATERAL-RATIO))))
          (let ((collateral-value-scaled (try! (safe-multiply collateral-value u100))))
            (asserts! (>= collateral-value-scaled required-collateral)
              ERR-BELOW-MIN-COLLATERAL
            )

            (map-set loans { user: tx-sender } {
              collateral-amount: current-collateral,
              borrowed-amount: amount,
              last-update: stacks-block-height,
              interest-rate: u5, ;; 5% APR baseline rate
            })

            (let ((new-borrow-balance (try! (safe-add (get-borrow-balance tx-sender) amount))))
              (map-set borrow-balances { user: tx-sender } new-borrow-balance)

              (let ((new-total-loans (try! (safe-add (var-get total-loans) amount))))
                (var-set total-loans new-total-loans)
                (ok true)
              )
            )
          )
        )
      )
    )
  )
)

;; Process Loan Repayment with Safe Math
(define-public (repay-loan (amount uint))
  (begin
    (try! (check-protocol-active))
    (try! (validate-amount amount))

    (let (
        (loan (unwrap! (get-loan tx-sender) ERR-LOAN-NOT-FOUND))
        (current-borrowed (get borrowed-amount loan))
      )
      (asserts! (<= amount current-borrowed) ERR-INVALID-AMOUNT)

      (let (
          (blocks-elapsed (- stacks-block-height (get last-update loan)))
          (interest-rate (get interest-rate loan))
        )
        ;; Safe interest calculation: (borrowed * rate * blocks) / (100 * 144 * 365)
        (let (
            (interest-numerator (try! (safe-multiply current-borrowed interest-rate)))
            (interest-numerator-2 (try! (safe-multiply interest-numerator blocks-elapsed)))
            (interest-denominator (* u100 (* u144 u365)))
            (interest-amount (/ interest-numerator-2 interest-denominator))
            (total-due (try! (safe-add amount interest-amount)))
          )
          (try! (stx-transfer? total-due tx-sender (as-contract tx-sender)))

          ;; Update loan state based on repayment type
          (if (is-eq amount current-borrowed)
            ;; Full repayment - close loan
            (begin
              (map-delete loans { user: tx-sender })
              (map-delete borrow-balances { user: tx-sender })
            )
            ;; Partial repayment - update loan
            (begin
              (map-set loans { user: tx-sender } {
                collateral-amount: (get collateral-amount loan),
                borrowed-amount: (- current-borrowed amount),
                last-update: stacks-block-height,
                interest-rate: (get interest-rate loan),
              })
              (map-set borrow-balances { user: tx-sender }
                (- (get-borrow-balance tx-sender) amount)
              )
            )
          )

          (var-set total-loans (- (var-get total-loans) amount))
          (ok true)
        )
      )
    )
  )
)

;; Execute Automated Liquidation with Safe Math
(define-public (liquidate (user principal))
  (begin
    (try! (check-protocol-active))

    (let (
        (loan (unwrap! (get-loan user) ERR-LOAN-NOT-FOUND))
        (collateral-ratio (unwrap! (get-current-collateral-ratio user) ERR-LOAN-NOT-FOUND))
      )
      (asserts! (is-price-valid) ERR-PRICE-EXPIRED)
      (asserts! (< collateral-ratio LIQUIDATION-THRESHOLD)
        ERR-INVALID-LIQUIDATION
      )

      (let (
          (collateral-amount (get collateral-amount loan))
          (borrowed-amount (get borrowed-amount loan))
          (penalty-amount (try! (safe-multiply borrowed-amount LIQUIDATION-PENALTY)))
          (penalty-scaled (/ penalty-amount u100))
          (liquidation-value (try! (safe-add borrowed-amount penalty-scaled)))
        )
        (asserts! (<= liquidation-value collateral-amount)
          ERR-INSUFFICIENT-BALANCE
        )

        (let ((remaining-collateral (- collateral-amount liquidation-value)))
          (try! (as-contract (stx-transfer? liquidation-value (as-contract tx-sender) tx-sender)))

          ;; Clean up loan records
          (map-delete loans { user: user })
          (map-delete borrow-balances { user: user })
          (map-set collateral-balances { user: user } u0)

          ;; Update protocol metrics
          (var-set total-loans (- (var-get total-loans) borrowed-amount))
          (var-set total-collateral
            (- (var-get total-collateral) collateral-amount)
          )

          ;; Return excess collateral to original borrower
          (if (> remaining-collateral u0)
            (try! (as-contract (stx-transfer? remaining-collateral (as-contract tx-sender) user)))
            true
          )

          (ok true)
        )
      )
    )
  )
)

;; Withdraw Collateral (for users without active loans)
(define-public (withdraw-collateral (amount uint))
  (begin
    (try! (check-protocol-active))
    (try! (validate-amount amount))

    (let (
        (current-collateral (get-collateral-balance tx-sender))
        (loan (get-loan tx-sender))
      )
      (asserts! (is-none loan) ERR-LOAN-EXISTS)
      (asserts! (<= amount current-collateral) ERR-INSUFFICIENT-BALANCE)

      (try! (as-contract (stx-transfer? amount (as-contract tx-sender) tx-sender)))

      (map-set collateral-balances { user: tx-sender }
        (- current-collateral amount)
      )

      (var-set total-collateral (- (var-get total-collateral) amount))
      (ok true)
    )
  )
)

;; GOVERNANCE & ADMINISTRATION

;; Update Protocol Fee Structure
(define-public (update-protocol-fee (new-fee uint))
  (begin
    (try! (check-authorization))
    (asserts! (<= new-fee MAX-FEE-PERCENTAGE) ERR-EXCEED-MAX-FEE)
    (var-set protocol-fee-percentage new-fee)
    (ok true)
  )
)

;; Emergency Protocol Control
(define-public (toggle-protocol-pause)
  (begin
    (try! (check-authorization))
    (var-set protocol-paused (not (var-get protocol-paused)))
    (ok true)
  )
)