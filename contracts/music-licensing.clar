;; TuneChain Music Licensing Smart Contract
;; Blockchain-based music licensing and royalty distribution system

;; Constants for error handling
(define-constant ERR-UNAUTHORIZED (err u1))
(define-constant ERR-NOT-FOUND (err u2))
(define-constant ERR-ALREADY-EXISTS (err u3))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u4))
(define-constant ERR-INVALID-LICENSE-TYPE (err u5))
(define-constant ERR-LICENSE-EXPIRED (err u6))
(define-constant ERR-INVALID-AMOUNT (err u7))
(define-constant ERR-NO-ROYALTIES-AVAILABLE (err u8))
(define-constant ERR-TRANSFER-FAILED (err u9))

;; License type constants
(define-constant LICENSE-STREAMING u1)
(define-constant LICENSE-COMMERCIAL u2)
(define-constant LICENSE-SYNC u3)
(define-constant LICENSE-EXCLUSIVE u4)

;; Platform fee percentage (2%)
(define-constant PLATFORM-FEE-PERCENT u2)
(define-constant PERCENT-MULTIPLIER u100)

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Track counter for unique IDs
(define-data-var track-counter uint u0)

;; License counter for unique IDs
(define-data-var license-counter uint u0)

;; Track information structure
(define-map tracks
    uint
    {
        title: (string-ascii 100),
        artist: (string-ascii 50),
        owner: principal,
        ipfs-hash: (string-ascii 100),
        duration: uint,
        genre: (string-ascii 30),
        release-date: uint,
        streaming-price: uint,
        commercial-price: uint,
        sync-price: uint,
        exclusive-price: uint,
        is-active: bool,
        total-plays: uint,
        total-earnings: uint
    }
)

;; License purchase records
(define-map licenses
    uint
    {
        track-id: uint,
        licensee: principal,
        license-type: uint,
        price-paid: uint,
        purchase-block: uint,
        expiry-block: uint,
        usage-limit: uint,
        usage-count: uint,
        is-active: bool
    }
)

;; Royalty balances for track owners
(define-map royalty-balances
    principal
    uint
)

;; Usage tracking for platforms
(define-map usage-records
    {track-id: uint, platform: principal}
    {
        total-plays: uint,
        last-reported: uint,
        total-revenue: uint
    }
)

;; Platform registrations
(define-map registered-platforms
    principal
    {
        name: (string-ascii 50),
        is-active: bool,
        registration-block: uint,
        total-reported-plays: uint
    }
)

;; Track ownership history for transfers
(define-map ownership-history
    uint
    (list 10 {previous-owner: principal, new-owner: principal, transfer-block: uint})
)

;; Helper function to get current block height
(define-private (get-current-block)
    stacks-block-height
)

;; Helper function to calculate platform fee
(define-private (calculate-platform-fee (amount uint))
    (/ (* amount PLATFORM-FEE-PERCENT) PERCENT-MULTIPLIER)
)

;; Helper function to calculate owner payment after fee
(define-private (calculate-owner-payment (amount uint))
    (- amount (calculate-platform-fee amount))
)

;; Register a new music track
(define-public (register-track
    (title (string-ascii 100))
    (artist (string-ascii 50))
    (ipfs-hash (string-ascii 100))
    (duration uint)
    (genre (string-ascii 30))
    (streaming-price uint)
    (commercial-price uint)
    (sync-price uint)
    (exclusive-price uint)
)
    (let
        (
            (new-track-id (+ (var-get track-counter) u1))
            (current-block (get-current-block))
        )
        (asserts! (> (len title) u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len artist) u0) ERR-INVALID-AMOUNT)
        (asserts! (> duration u0) ERR-INVALID-AMOUNT)
        (asserts! (> streaming-price u0) ERR-INVALID-AMOUNT)
        
        ;; Store track information
        (map-set tracks new-track-id
            {
                title: title,
                artist: artist,
                owner: tx-sender,
                ipfs-hash: ipfs-hash,
                duration: duration,
                genre: genre,
                release-date: current-block,
                streaming-price: streaming-price,
                commercial-price: commercial-price,
                sync-price: sync-price,
                exclusive-price: exclusive-price,
                is-active: true,
                total-plays: u0,
                total-earnings: u0
            }
        )
        
        ;; Initialize ownership history
        (map-set ownership-history new-track-id (list))
        
        ;; Update track counter
        (var-set track-counter new-track-id)
        
        (ok new-track-id)
    )
)

;; Purchase a license for a track
(define-public (purchase-license
    (track-id uint)
    (license-type uint)
    (usage-limit uint)
    (duration-blocks uint)
)
    (let
        (
            (track-info (unwrap! (map-get? tracks track-id) ERR-NOT-FOUND))
            (new-license-id (+ (var-get license-counter) u1))
            (current-block (get-current-block))
            (expiry-block (+ current-block duration-blocks))
            (price (get-license-price track-info license-type))
        )
        (asserts! (get is-active track-info) ERR-NOT-FOUND)
        (asserts! (is-valid-license-type license-type) ERR-INVALID-LICENSE-TYPE)
        (asserts! (> usage-limit u0) ERR-INVALID-AMOUNT)
        (asserts! (> duration-blocks u0) ERR-INVALID-AMOUNT)
        
        ;; Transfer payment to contract
        (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
        
        ;; Calculate and distribute payments
        (let
            (
                (platform-fee (calculate-platform-fee price))
                (owner-payment (calculate-owner-payment price))
                (track-owner (get owner track-info))
            )
            ;; Transfer payment to track owner
            (try! (as-contract (stx-transfer? owner-payment tx-sender track-owner)))
            
            ;; Update royalty balance
            (map-set royalty-balances track-owner
                (+ (default-to u0 (map-get? royalty-balances track-owner)) owner-payment)
            )
            
            ;; Create license record
            (map-set licenses new-license-id
                {
                    track-id: track-id,
                    licensee: tx-sender,
                    license-type: license-type,
                    price-paid: price,
                    purchase-block: current-block,
                    expiry-block: expiry-block,
                    usage-limit: usage-limit,
                    usage-count: u0,
                    is-active: true
                }
            )
            
            ;; Update track earnings
            (map-set tracks track-id
                (merge track-info {total-earnings: (+ (get total-earnings track-info) price)})
            )
            
            ;; Update license counter
            (var-set license-counter new-license-id)
            
            (ok new-license-id)
        )
    )
)

;; Get license price based on type
(define-private (get-license-price (track-info (tuple (title (string-ascii 100)) (artist (string-ascii 50)) (owner principal) (ipfs-hash (string-ascii 100)) (duration uint) (genre (string-ascii 30)) (release-date uint) (streaming-price uint) (commercial-price uint) (sync-price uint) (exclusive-price uint) (is-active bool) (total-plays uint) (total-earnings uint))) (license-type uint))
    (if (is-eq license-type LICENSE-STREAMING)
        (get streaming-price track-info)
        (if (is-eq license-type LICENSE-COMMERCIAL)
            (get commercial-price track-info)
            (if (is-eq license-type LICENSE-SYNC)
                (get sync-price track-info)
                (get exclusive-price track-info)
            )
        )
    )
)

;; Validate license type
(define-private (is-valid-license-type (license-type uint))
    (or
        (is-eq license-type LICENSE-STREAMING)
        (or
            (is-eq license-type LICENSE-COMMERCIAL)
            (or
                (is-eq license-type LICENSE-SYNC)
                (is-eq license-type LICENSE-EXCLUSIVE)
            )
        )
    )
)

;; Register a music platform
(define-public (register-platform (platform-name (string-ascii 50)))
    (let
        (
            (current-block (get-current-block))
        )
        (asserts! (is-none (map-get? registered-platforms tx-sender)) ERR-ALREADY-EXISTS)
        (asserts! (> (len platform-name) u0) ERR-INVALID-AMOUNT)
        
        (map-set registered-platforms tx-sender
            {
                name: platform-name,
                is-active: true,
                registration-block: current-block,
                total-reported-plays: u0
            }
        )
        
        (ok true)
    )
)

;; Report music usage by platforms
(define-public (report-usage
    (track-id uint)
    (play-count uint)
    (revenue uint)
)
    (let
        (
            (track-info (unwrap! (map-get? tracks track-id) ERR-NOT-FOUND))
            (platform-info (unwrap! (map-get? registered-platforms tx-sender) ERR-UNAUTHORIZED))
            (current-block (get-current-block))
            (usage-key {track-id: track-id, platform: tx-sender})
            (existing-usage (default-to {total-plays: u0, last-reported: u0, total-revenue: u0} 
                            (map-get? usage-records usage-key)))
        )
        (asserts! (get is-active track-info) ERR-NOT-FOUND)
        (asserts! (get is-active platform-info) ERR-UNAUTHORIZED)
        (asserts! (> play-count u0) ERR-INVALID-AMOUNT)
        
        ;; Update usage records
        (map-set usage-records usage-key
            {
                total-plays: (+ (get total-plays existing-usage) play-count),
                last-reported: current-block,
                total-revenue: (+ (get total-revenue existing-usage) revenue)
            }
        )
        
        ;; Update track total plays
        (map-set tracks track-id
            (merge track-info {total-plays: (+ (get total-plays track-info) play-count)})
        )
        
        ;; Update platform stats
        (map-set registered-platforms tx-sender
            (merge platform-info 
                {total-reported-plays: (+ (get total-reported-plays platform-info) play-count)}
            )
        )
        
        ;; If revenue is provided, add to owner's royalty balance
        (if (> revenue u0)
            (let
                (
                    (track-owner (get owner track-info))
                    (owner-revenue (calculate-owner-payment revenue))
                )
                (map-set royalty-balances track-owner
                    (+ (default-to u0 (map-get? royalty-balances track-owner)) owner-revenue)
                )
                (ok true)
            )
            (ok true)
        )
    )
)

;; Claim accumulated royalties
(define-public (claim-royalties)
    (let
        (
            (balance (default-to u0 (map-get? royalty-balances tx-sender)))
        )
        (asserts! (> balance u0) ERR-NO-ROYALTIES-AVAILABLE)
        
        ;; Reset balance before transfer to prevent reentrancy
        (map-set royalty-balances tx-sender u0)
        
        ;; Transfer royalties to user
        (match (as-contract (stx-transfer? balance tx-sender tx-sender))
            success (ok balance)
            error (begin
                ;; Restore balance if transfer fails
                (map-set royalty-balances tx-sender balance)
                ERR-TRANSFER-FAILED
            )
        )
    )
)

;; Transfer track ownership
(define-public (transfer-track-ownership (track-id uint) (new-owner principal))
    (let
        (
            (track-info (unwrap! (map-get? tracks track-id) ERR-NOT-FOUND))
            (current-block (get-current-block))
            (current-history (default-to (list) (map-get? ownership-history track-id)))
        )
        (asserts! (is-eq (get owner track-info) tx-sender) ERR-UNAUTHORIZED)
        (asserts! (not (is-eq tx-sender new-owner)) ERR-INVALID-AMOUNT)
        
        ;; Update track owner
        (map-set tracks track-id
            (merge track-info {owner: new-owner})
        )
        
        ;; Add to ownership history
        (let
            (
                (new-entry {previous-owner: tx-sender, new-owner: new-owner, transfer-block: current-block})
                (updated-history (unwrap! (as-max-len? (append current-history new-entry) u10) ERR-INVALID-AMOUNT))
            )
            (map-set ownership-history track-id updated-history)
        )
        
        (ok true)
    )
)

;; Update track pricing
(define-public (update-track-pricing
    (track-id uint)
    (streaming-price uint)
    (commercial-price uint)
    (sync-price uint)
    (exclusive-price uint)
)
    (let
        (
            (track-info (unwrap! (map-get? tracks track-id) ERR-NOT-FOUND))
        )
        (asserts! (is-eq (get owner track-info) tx-sender) ERR-UNAUTHORIZED)
        (asserts! (> streaming-price u0) ERR-INVALID-AMOUNT)
        
        (map-set tracks track-id
            (merge track-info
                {
                    streaming-price: streaming-price,
                    commercial-price: commercial-price,
                    sync-price: sync-price,
                    exclusive-price: exclusive-price
                }
            )
        )
        
        (ok true)
    )
)

;; Deactivate/reactivate track
(define-public (toggle-track-status (track-id uint))
    (let
        (
            (track-info (unwrap! (map-get? tracks track-id) ERR-NOT-FOUND))
        )
        (asserts! (is-eq (get owner track-info) tx-sender) ERR-UNAUTHORIZED)
        
        (map-set tracks track-id
            (merge track-info {is-active: (not (get is-active track-info))})
        )
        
        (ok (not (get is-active track-info)))
    )
)

;; Read-only function: Get track information
(define-read-only (get-track-info (track-id uint))
    (map-get? tracks track-id)
)

;; Read-only function: Get license information
(define-read-only (get-license-info (license-id uint))
    (map-get? licenses license-id)
)

;; Read-only function: Get royalty balance
(define-read-only (get-royalty-balance (owner principal))
    (default-to u0 (map-get? royalty-balances owner))
)

;; Read-only function: Get usage statistics
(define-read-only (get-usage-stats (track-id uint) (platform principal))
    (map-get? usage-records {track-id: track-id, platform: platform})
)

;; Read-only function: Get platform info
(define-read-only (get-platform-info (platform principal))
    (map-get? registered-platforms platform)
)

;; Read-only function: Get ownership history
(define-read-only (get-ownership-history (track-id uint))
    (map-get? ownership-history track-id)
)

;; Read-only function: Get track count
(define-read-only (get-track-count)
    (var-get track-counter)
)

;; Read-only function: Get license count
(define-read-only (get-license-count)
    (var-get license-counter)
)

;; Read-only function: Check if license is valid and active
(define-read-only (is-license-valid (license-id uint))
    (match (map-get? licenses license-id)
        license-info
        (and
            (get is-active license-info)
            (< (get-current-block) (get expiry-block license-info))
            (< (get usage-count license-info) (get usage-limit license-info))
        )
        false
    )
)

;; Read-only function: Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Admin function: Update contract owner (only current owner)
(define-public (update-contract-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

