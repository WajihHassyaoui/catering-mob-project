# Platter Catering — Liste et Description des Classes du Projet

Ce document répertorie et décrit les **26 classes de domaine** principales (gérées par Prisma au niveau de la base de données et implémentées en Dart dans le dossier `shared/models/`) ainsi que les **6 classes système/utilitaires** clés de l'application.

---

## 🥗 1. Classes de Domaine (Entités de Base de Données) — 26 Classes

### 🔑 Gestion des Identités & Accès
1. **`User`** : Représente le compte utilisateur principal. Il stocke les profils (nom, email, hash de mot de passe, téléphone), le rôle d'accès (`CLIENT`, `COMPANY_ADMIN`, `PLATTER_ADMIN`), l'avatar et les préférences alimentaires/allergies de personnalisation.
2. **`RefreshToken`** : Gère la persistance et la rotation sécurisée des sessions de connexion. Il suit les empreintes de jetons par famille (`family`), l'adresse IP et le navigateur (`userAgent`) pour prévenir le détournement de session.

### 🏢 Portail Entreprises & Collaboration
3. **`Company`** : Profil de l'entreprise cliente. Gère les coordonnées de facturation, la limite globale de dépenses quotidiennes autorisée pour les équipes, l'état d'approbation administrative (`PENDING`, `APPROVED`, etc.) et le code d'invitation unique permettant l'auto-affiliation des employés.
4. **`CompanyMember`** : Table d'association entre `User` et `Company`. Définit le rôle interne (ex: "RH", "Employé"), le département de rattachement, les autorisations de dépenses individuelles et les permissions d'administration de la facturation.
5. **`Department`** : Représente un département ou un centre de coûts au sein d'une entreprise pour simplifier l'imputation analytique des budgets repas.
6. **`Address`** : Représente une adresse de livraison (rue, ville, état, code postal, coordonnées GPS latitude/longitude) associée à un utilisateur ou à une entreprise.

### 🍽️ Catalogue & Gestion des Repas
7. **`Meal`** : Représente un repas gourmet du catalogue. Contient le prix, la description, la valeur calorique, les ingrédients, la notation moyenne, le temps de préparation et les liaisons vers les allergènes et étiquettes diététiques.
8. **`MealCategory`** : Segment du menu (ex: "Bowls", "Salades", "Desserts") servant à regrouper et trier les repas sur l'interface utilisateur.
9. **`MealOption`** : Options configurables pour un repas (ex: taille du plat, suppléments de protéines) associées à des deltas (modificateurs) de prix.
10. **`Allergen`** : Liste normalisée des allergènes (ex: "Arachides", "Gluten", "Lactose") pour le filtrage sécuritaire des repas.
11. **`DietaryTag`** : Étiquettes de régimes (ex: "Végan", "Végétarien", "Kéto") avec codes couleurs associés pour le guidage visuel des utilisateurs.
12. **`Favorite`** : Gère la relation favoris ("J'aime") entre un utilisateur et un repas pour personnaliser l'affichage du flux d'accueil.
13. **`Review`** : Note (1 à 5) et commentaire rédigés par un client pour un repas spécifique.

### 🛒 Commandes & Livraison
14. **`Order`** : Représente une commande finale facturable. Suit le statut de livraison (`PENDING` ➔ `DELIVERED`), les totaux financiers (sous-total, livraison, taxes, codes promotionnels), le mode de paiement et la liaison optionnelle avec une commande groupée.
15. **`OrderItem`** : Ligne d'achat individuelle figée dans une commande. Stocke la quantité, les notes spéciales du chef et le prix unitaire du repas au moment de la transaction.
16. **`OrderStatusLog`** : Journal d'audit retraçant l'historique des changements de statut d'une commande (préparation, livraison) avec l'identité de l'opérateur logistique responsable.

### 👥 Commandes Groupées
17. **`GroupOrder`** : Session de commande groupée planifiée par une entreprise ou un utilisateur. Elle regroupe plusieurs commandes d'employés sous un code de partage unique (`joinCode`), avec une date limite de validation et un budget max par personne.
18. **`GroupOrderParticipant`** : Liaison entre un participant et une session active de commande groupée. Suit si l'employé a soumis son choix avant la date limite.
19. **`GroupOrderItem`** : Liste temporaire des repas choisis par un participant dans le panier de la commande groupée.

### 🎪 Traiteur & Événementiel (Catering)
20. **`CateringPackage`** : Package traiteur standard (ex: buffet de direction, cocktail dinatoire). Définit le prix par personne, le nombre de convives min/max et la liste des services inclus.
21. **`CateringRequest`** : Formulaire de demande de réservation d'événement (lieu, date, nombre d'invités, restrictions diététiques, formule choisie, budget global).
22. **`CateringQuote`** : Devis personnalisé émis par l'administrateur en réponse à une demande d'événement. Contient le détail chiffré et la date de validité de l'offre.

### 💳 Facturation & Tracabilité
23. **`Invoice`** : Facture générée pour régler les commandes individuelles, collectives ou traiteur. Calcule les taxes et suit les états de paiement (`PAID`, `OVERDUE`).
24. **`InvoiceItem`** : Ligne de détail d'une facture comptable.
25. **`Payment`** : Enregistrement de transaction monétaire relié à Stripe ou ACH. Suit la réussite ou l'échec du prélèvement.
26. **`AuditLog`** : Journal de sécurité retraçant toutes les actions critiques des administrateurs et des compagnies à des fins de conformité d'entreprise.

---

## 🛠️ 2. Classes Système & Utilitaires (Frontend) — 6 Classes

Ces classes définissent l'architecture technique globale du client mobile :

1. **`AppColors`** : Centralise tous les codes couleurs hexadécimaux et dégradés (gradients) de la charte graphique de l'application (terracotta, charcoal, etc.).
2. **`AppTypography`** : Gère la charte typographique (liaisons avec Google Fonts : Outfit pour les titres d'affichage et Inter pour le corps du texte).
3. **`AppSpacing` / `AppRadius`** : Définit les constantes de marges, de paddings et d'arrondis des cartes (Glassmorphism) pour garantir la cohérence esthétique.
4. **`AppValidators`** : Regroupe les méthodes de validation de formulaires (adresses emails professionnelles, mots de passe complexes, formats de téléphones).
5. **`ApiClient`** : Moteur réseau basé sur la bibliothèque `Dio`. Configure les délais d'attente, les intercepteurs JWT et le renouvellement automatique des tokens d'accès expirés.
6. **`SecureStorage`** : Abstraction de persistance sécurisée pour stocker les clés d'accès chiffrées sur le trousseau de clés du smartphone (iOS Keychain / Android Keystore).
