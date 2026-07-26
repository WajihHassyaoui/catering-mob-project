# Platter Catering — Class Diagram (Diagramme de Classe)

Ce diagramme de classe modélise les entités du domaine, leurs attributs clés, leurs méthodes/types et leurs relations d'association. Il est basé sur le schéma de base de données PostgreSQL (Prisma) du backend et les modèles de données structurées du frontend.

```mermaid
classDiagram
    class User {
        +String id
        +String email
        +String passwordHash
        +String fullName
        +String phone
        +UserRole role
        +String avatarUrl
        +Boolean isEmailVerified
        +Boolean isActive
        +String companyId
        +String[] dietaryPreferences
        +String[] allergyTags
        +DateTime createdAt
        +DateTime updatedAt
        +DateTime deletedAt
    }
    class RefreshToken {
        +String id
        +String userId
        +String tokenHash
        +String family
        +String userAgent
        +String ipAddress
        +DateTime expiresAt
        +DateTime revokedAt
    }
    class Company {
        +String id
        +String name
        +String email
        +String phone
        +String website
        +String industry
        +String size
        +CompanyStatus status
        +String logoUrl
        +String description
        +String adminUserId
        +String billingEmail
        +String taxId
        +Decimal dailySpendingLimit
        +String inviteCode
        +DateTime approvedAt
        +String approvedById
        +String rejectionReason
        +DateTime createdAt
        +DateTime updatedAt
    }
    class CompanyMember {
        +String id
        +String companyId
        +String userId
        +String department
        +String roleInCompany
        +CompanyMemberStatus status
        +Decimal spendingLimit
        +Json permissions
        +DateTime joinedAt
    }
    class Address {
        +String id
        +String userId
        +String label
        +String street
        +String city
        +String state
        +String zip
        +String country
        +Boolean isDefault
        +Float latitude
        +Float longitude
    }
    class Meal {
        +String id
        +String name
        +String description
        +Decimal price
        +String categoryId
        +String imageUrl
        +Int calories
        +String[] ingredients
        +Int preparationTimeMinutes
        +Boolean isAvailable
        +Boolean isFeatured
        +Decimal rating
        +Int reviewCount
    }
    class MealCategory {
        +String id
        +String name
        +String iconEmoji
        +String imageUrl
        +Boolean isActive
        +Int sortOrder
    }
    class MealOption {
        +String id
        +String mealId
        +String groupName
        +String name
        +Decimal priceDelta
        +Boolean isDefault
    }
    class Order {
        +String id
        +String orderNumber
        +String userId
        +String companyId
        +OrderStatus status
        +String addressId
        +String deliveryAddress
        +DateTime deliveryDate
        +String deliveryTime
        +Decimal subtotal
        +Decimal deliveryFee
        +Decimal tax
        +Decimal discount
        +Decimal total
        +String promoCode
        +String paymentMethod
        +PaymentStatus paymentStatus
        +String notes
        +String departmentCode
        +String groupOrderId
        +DateTime createdAt
    }
    class OrderItem {
        +String id
        +String orderId
        +String mealId
        +String mealName
        +String mealImageUrl
        +Decimal unitPrice
        +Int quantity
        +String notes
    }
    class OrderStatusLog {
        +String id
        +String orderId
        +OrderStatus status
        +String note
        +String changedById
        +DateTime createdAt
    }
    class GroupOrder {
        +String id
        +String name
        +String creatorId
        +String companyId
        +GroupOrderStatus status
        +String menuPackageId
        +String menuPackageName
        +String deliveryAddress
        +DateTime deliveryDate
        +String deliveryTime
        +DateTime orderDeadline
        +String joinCode
        +Int maxParticipants
        +Decimal estimatedTotal
        +Decimal budgetPerPerson
        +String paymentMethod
        +String notes
    }
    class GroupOrderParticipant {
        +String id
        +String groupOrderId
        +String userId
        +String department
        +Boolean hasSubmitted
        +DateTime submittedAt
    }
    class GroupOrderItem {
        +String id
        +String participantId
        +String mealId
        +String mealName
        +Decimal unitPrice
        +Int quantity
        +String notes
    }
    class CateringPackage {
        +String id
        +String name
        +String description
        +Decimal pricePerPerson
        +Int minGuests
        +Int maxGuests
        +String[] includedItems
        +String imageUrl
        +String[] suitableEventTypes
        +String[] serviceTypes
        +String[] dietaryOptions
        +Boolean isAvailable
    }
    class CateringRequest {
        +String id
        +String companyId
        +String userId
        +String contactPerson
        +String workEmail
        +String phone
        +String eventType
        +DateTime eventDate
        +String eventTime
        +String eventLocation
        +Int numberOfGuests
        +String packageId
        +String[] dietaryRestrictions
        +String serviceType
        +String budgetRange
        +String specialRequests
        +CateringRequestStatus status
        +Decimal quotedPrice
        +String adminNotes
        +DateTime respondedAt
    }
    class CateringQuote {
        +String id
        +String cateringRequestId
        +Decimal amount
        +String currency
        +String notes
        +Json lineItems
        +DateTime validUntil
        +CateringQuoteStatus status
        +String createdById
    }
    class Invoice {
        +String id
        +String invoiceNumber
        +String companyId
        +String orderId
        +String groupOrderId
        +String cateringRequestId
        +InvoiceType type
        +Decimal subtotal
        +Decimal tax
        +Decimal total
        +InvoiceStatus status
        +DateTime issuedAt
        +DateTime dueDate
        +DateTime paidAt
        +String paymentReference
        +String notes
        +String createdById
    }
    class InvoiceItem {
        +String id
        +String invoiceId
        +String description
        +Int quantity
        +Decimal unitPrice
        +Decimal total
    }
    class Payment {
        +String id
        +String userId
        +String companyId
        +String orderId
        +String invoiceId
        +Decimal amount
        +String currency
        +String method
        +PaymentStatus status
        +String provider
        +String providerIntentId
        +String providerReference
        +String failureReason
        +Json metadata
    }

    %% Relations d'associations & multiplicités
    User "1" --> "0..*" RefreshToken : generates
    User "1" --> "0..*" Address : owns
    User "1" --> "0..*" Order : places
    User "1" --> "0..*" GroupOrder : creates (creator)
    User "1" --> "0..*" GroupOrderParticipant : participates
    User "1" --> "0..*" CateringRequest : requests
    User "1" --> "0..*" CateringQuote : creates
    User "1" --> "0..*" Invoice : issues
    User "1" --> "0..*" Payment : pays

    Company "1" --> "1" User : admin (adminUserId)
    Company "1" --> "0..*" User : employees (companyId)
    Company "1" --> "0..*" CompanyMember : members
    Company "1" --> "0..*" Order : places
    Company "1" --> "0..*" GroupOrder : initiates
    Company "1" --> "0..*" CateringRequest : books
    Company "1" --> "0..*" Invoice : receives
    Company "1" --> "0..*" Payment : issues

    CompanyMember "1" --> "1" User : maps
    CompanyMember "1" --> "1" Company : belongs_to

    Address "1" --> "0..*" Order : delivery_to

    Meal "0..*" --> "1" MealCategory : categorized_by
    Meal "1" --> "0..*" MealOption : has
    MealOption "1" --> "1" Meal : belongs_to

    Order "1" --> "0..*" OrderItem : contains
    Order "1" --> "0..*" OrderStatusLog : logs
    Order "0..1" --> "1" GroupOrder : associated_with
    Order "1" --> "0..1" Invoice : billed_by
    Order "1" --> "0..*" Payment : matches

    OrderItem "1" --> "0..1" Meal : instances
    OrderStatusLog "1" --> "0..1" User : changed_by

    GroupOrder "1" --> "0..* " GroupOrderParticipant : has
    GroupOrder "1" --> "0..*" Order : generates
    GroupOrderParticipant "1" --> "0..*" GroupOrderItem : chooses
    GroupOrderParticipant "1" --> "1" User : represents
    GroupOrderItem "1" --> "0..1" Meal : instances

    CateringRequest "1" --> "0..1" Company : booked_by
    CateringRequest "1" --> "1" User : requested_by
    CateringRequest "1" --> "0..1" CateringPackage : package_ref
    CateringRequest "1" --> "0..*" CateringQuote : quoted_in
    CateringRequest "1" --> "0..1" Invoice : bills

    CateringQuote "1" --> "1" CateringRequest : quote_for
    CateringQuote "1" --> "0..1" User : created_by

    Invoice "1" --> "0..*" InvoiceItem : has
    Invoice "1" --> "0..*" Payment : settled_by
    Invoice "1" --> "0..1" User : created_by
    Invoice "1" --> "0..1" Company : bills
    Invoice "1" --> "0..1" Order : billing_for
    Invoice "1" --> "0..1" CateringRequest : billing_for

    Payment "1" --> "0..1" User : paid_by
    Payment "1" --> "0..1" Company : paid_by
    Payment "1" --> "0..1" Order : pays_for
    Payment "1" --> "0..1" Invoice : pays_for
```
