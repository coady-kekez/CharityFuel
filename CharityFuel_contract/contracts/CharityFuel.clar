;; title: CharityFuel
;; version: 1.0.0
;; summary: Nonprofit platform where donors purchase gas tokens, with proceeds funding both donations and operational costs
;; description: This contract allows donors to purchase gas tokens (CharityFuel tokens) that can be used to make donations.
;;              A percentage of each purchase goes to operational costs, while the remainder supports the donation pool.

;; traits
;;

;; token definitions
;; Define the CharityFuel fungible token
(define-fungible-token charity-fuel-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-invalid-percentage (err u103))
(define-constant err-not-enough-stx (err u104))
(define-constant err-transfer-failed (err u105))
(define-constant err-invalid-recipient (err u106))

;; Token price: 1 gas token = 1 STX (in microSTX, so 1000000 microSTX = 1 STX)
(define-constant token-price u1000000)

;; data vars
;;
;; Operational cost percentage (basis points: 100 = 1%, 1000 = 10%, etc.)
(define-data-var operational-cost-percentage uint u1000) ;; Default 10%

;; Total STX collected for operations
(define-data-var total-operational-funds uint u0)

;; Total STX collected for donations
(define-data-var total-donation-pool uint u0)

;; Total gas tokens purchased
(define-data-var total-tokens-purchased uint u0)

;; data maps
;;
;; Track donor contributions
(define-map donor-stats
    principal
    {
        total-purchased: uint,
        total-donated: uint,
        last-purchase-block: uint
    }
)

;; Track charities/recipients
(define-map approved-charities
    principal
    {
        total-received: uint,
        is-active: bool
    }
)

;; public functions
;;

;; Purchase gas tokens with STX
;; The STX payment is split between operational costs and the donation pool
(define-public (purchase-gas-tokens (amount uint))
    (let
        (
            (stx-amount (* amount token-price))
            (op-cost-bps (var-get operational-cost-percentage))
            (operational-amount (/ (* stx-amount op-cost-bps) u10000))
            (donation-amount (- stx-amount operational-amount))
            (current-stats (default-to
                {total-purchased: u0, total-donated: u0, last-purchase-block: u0}
                (map-get? donor-stats tx-sender)))
        )
        ;; Validate amount
        (asserts! (> amount u0) err-invalid-amount)

        ;; Transfer STX from buyer to contract
        (try! (stx-transfer? stx-amount tx-sender (as-contract tx-sender)))

        ;; Mint gas tokens to buyer
        (try! (ft-mint? charity-fuel-token amount tx-sender))

        ;; Update operational funds
        (var-set total-operational-funds (+ (var-get total-operational-funds) operational-amount))

        ;; Update donation pool
        (var-set total-donation-pool (+ (var-get total-donation-pool) donation-amount))

        ;; Update total tokens purchased
        (var-set total-tokens-purchased (+ (var-get total-tokens-purchased) amount))

        ;; Update donor stats
        (map-set donor-stats tx-sender {
            total-purchased: (+ (get total-purchased current-stats) amount),
            total-donated: (get total-donated current-stats),
            last-purchase-block: stacks-block-height
        })

        (ok amount)
    )
)

;; Make a donation using gas tokens
;; Burns the donor's gas tokens and transfers STX from donation pool to charity
(define-public (donate (amount uint) (recipient principal))
    (let
        (
            (stx-amount (* amount token-price))
            (charity-info (map-get? approved-charities recipient))
            (current-stats (default-to
                {total-purchased: u0, total-donated: u0, last-purchase-block: u0}
                (map-get? donor-stats tx-sender)))
        )
        ;; Validate amount
        (asserts! (> amount u0) err-invalid-amount)

        ;; Check if charity is approved and active
        (asserts! (is-some charity-info) err-invalid-recipient)
        (asserts! (get is-active (unwrap-panic charity-info)) err-invalid-recipient)

        ;; Check donor has enough gas tokens
        (asserts! (>= (ft-get-balance charity-fuel-token tx-sender) amount) err-insufficient-balance)

        ;; Check donation pool has enough STX
        (asserts! (>= (var-get total-donation-pool) stx-amount) err-not-enough-stx)

        ;; Burn donor's gas tokens
        (try! (ft-burn? charity-fuel-token amount tx-sender))

        ;; Transfer STX from contract to charity
        (try! (as-contract (stx-transfer? stx-amount tx-sender recipient)))

        ;; Update donation pool
        (var-set total-donation-pool (- (var-get total-donation-pool) stx-amount))

        ;; Update donor stats
        (map-set donor-stats tx-sender {
            total-purchased: (get total-purchased current-stats),
            total-donated: (+ (get total-donated current-stats) amount),
            last-purchase-block: (get last-purchase-block current-stats)
        })

        ;; Update charity stats
        (map-set approved-charities recipient {
            total-received: (+ (get total-received (unwrap-panic charity-info)) stx-amount),
            is-active: true
        })

        (ok stx-amount)
    )
)

;; Add or update an approved charity (owner only)
(define-public (add-charity (charity principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set approved-charities charity {
            total-received: u0,
            is-active: true
        }))
    )
)

;; Deactivate a charity (owner only)
(define-public (deactivate-charity (charity principal))
    (let
        (
            (charity-info (unwrap! (map-get? approved-charities charity) err-invalid-recipient))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set approved-charities charity {
            total-received: (get total-received charity-info),
            is-active: false
        }))
    )
)

;; Reactivate a charity (owner only)
(define-public (reactivate-charity (charity principal))
    (let
        (
            (charity-info (unwrap! (map-get? approved-charities charity) err-invalid-recipient))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set approved-charities charity {
            total-received: (get total-received charity-info),
            is-active: true
        }))
    )
)

;; Update operational cost percentage (owner only)
;; Percentage is in basis points (100 = 1%, 1000 = 10%, 10000 = 100%)
(define-public (set-operational-cost (new-percentage uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-percentage u10000) err-invalid-percentage)
        (ok (var-set operational-cost-percentage new-percentage))
    )
)

;; Withdraw operational funds (owner only)
(define-public (withdraw-operational-funds (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount (var-get total-operational-funds)) err-insufficient-balance)

        ;; Transfer STX from contract to owner
        (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))

        ;; Update operational funds
        (var-set total-operational-funds (- (var-get total-operational-funds) amount))

        (ok amount)
    )
)

;; read only functions
;;

;; Get the balance of gas tokens for a principal
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance charity-fuel-token account))
)

;; Get total supply of gas tokens
(define-read-only (get-total-supply)
    (ok (ft-get-supply charity-fuel-token))
)

;; Get donor statistics
(define-read-only (get-donor-stats (donor principal))
    (ok (map-get? donor-stats donor))
)

;; Get charity information
(define-read-only (get-charity-info (charity principal))
    (ok (map-get? approved-charities charity))
)

;; Get current operational cost percentage
(define-read-only (get-operational-cost-percentage)
    (ok (var-get operational-cost-percentage))
)

;; Get total operational funds available
(define-read-only (get-operational-funds)
    (ok (var-get total-operational-funds))
)

;; Get total donation pool available
(define-read-only (get-donation-pool)
    (ok (var-get total-donation-pool))
)

;; Get total tokens purchased
(define-read-only (get-total-tokens-purchased)
    (ok (var-get total-tokens-purchased))
)

;; Get token price in microSTX
(define-read-only (get-token-price)
    (ok token-price)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok contract-owner)
)

;; Calculate how much STX would go to operations and donations for a token purchase
(define-read-only (calculate-purchase-split (token-amount uint))
    (let
        (
            (stx-amount (* token-amount token-price))
            (op-cost-bps (var-get operational-cost-percentage))
            (operational-amount (/ (* stx-amount op-cost-bps) u10000))
            (donation-amount (- stx-amount operational-amount))
        )
        (ok {
            total-stx: stx-amount,
            operational: operational-amount,
            donation: donation-amount
        })
    )
)

;; private functions
;;
