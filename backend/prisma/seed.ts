/* eslint-disable no-console */
import {
  CateringQuoteStatus,
  CateringRequestStatus,
  CompanyMemberStatus,
  CompanyStatus,
  GroupOrderStatus,
  InvoiceStatus,
  InvoiceType,
  MealPrepStatus,
  NotificationType,
  OrderStatus,
  Prisma,
  PrismaClient,
  UserRole,
} from '@prisma/client';
import * as bcrypt from 'bcrypt';

const prisma = new PrismaClient();
const ROUNDS = 12;
const hash = (plain: string) => bcrypt.hash(plain, ROUNDS);

// Permission presets (snake_case to match the wire/Flutter contract).
const employeePerms = {
  can_join_group_orders: true,
  can_create_group_orders: false,
  can_place_individual_orders: true,
  can_request_catering: false,
  can_approve_orders: false,
  can_view_company_orders: false,
  can_manage_billing: false,
  is_company_admin: false,
};
const adminPerms = {
  can_join_group_orders: true,
  can_create_group_orders: true,
  can_place_individual_orders: true,
  can_request_catering: true,
  can_approve_orders: true,
  can_view_company_orders: true,
  can_manage_billing: true,
  is_company_admin: true,
};

async function seedTaxonomy() {
  const allergens = ['Nuts', 'Dairy', 'Gluten', 'Eggs', 'Soy', 'Shellfish', 'Fish', 'Sesame'];
  for (const name of allergens) {
    await prisma.allergen.upsert({ where: { name }, update: {}, create: { name } });
  }

  const tags = ['Vegetarian', 'Vegan', 'Gluten-Free', 'High Protein', 'Low Carb', 'Healthy', 'Spicy', 'Halal'];
  for (const name of tags) {
    await prisma.dietaryTag.upsert({ where: { name }, update: {}, create: { name } });
  }

  const categories = [
    { name: 'Bowls', iconEmoji: '🥗' },
    { name: 'Sandwiches', iconEmoji: '🥪' },
    { name: 'Salads', iconEmoji: '🥬' },
    { name: 'Mains', iconEmoji: '🍽️' },
    { name: 'Breakfast', iconEmoji: '🍳' },
    { name: 'Beverages', iconEmoji: '🥤' },
  ];
  const categoryIds: Record<string, string> = {};
  for (const [i, c] of categories.entries()) {
    const cat = await prisma.mealCategory.upsert({
      where: { name: c.name },
      update: { iconEmoji: c.iconEmoji, sortOrder: i },
      create: { ...c, sortOrder: i },
    });
    categoryIds[c.name] = cat.id;
  }
  return categoryIds;
}

async function upsertMeal(data: {
  name: string;
  description: string;
  price: number;
  categoryId: string;
  calories: number;
  prep: number;
  allergens?: string[];
  dietaryTags?: string[];
  featured?: boolean;
  imageUrl?: string;
}) {
  const existing = await prisma.meal.findFirst({ where: { name: data.name } });
  const payload: Prisma.MealCreateInput = {
    name: data.name,
    description: data.description,
    price: new Prisma.Decimal(data.price),
    category: { connect: { id: data.categoryId } },
    calories: data.calories,
    preparationTimeMinutes: data.prep,
    isFeatured: data.featured ?? false,
    imageUrl: data.imageUrl,
    rating: new Prisma.Decimal((4 + Math.random()).toFixed(2)),
    reviewCount: Math.floor(Math.random() * 200),
    allergens: data.allergens?.length
      ? { connectOrCreate: data.allergens.map((name) => ({ where: { name }, create: { name } })) }
      : undefined,
    dietaryTags: data.dietaryTags?.length
      ? { connectOrCreate: data.dietaryTags.map((name) => ({ where: { name }, create: { name } })) }
      : undefined,
  };
  if (existing) {
    return prisma.meal.update({ where: { id: existing.id }, data: payload });
  }
  return prisma.meal.create({ data: payload });
}

async function seedMeals(categoryIds: Record<string, string>) {
  const meals = await Promise.all([
    upsertMeal({
      name: 'Grilled Chicken Bowl',
      description: 'Char-grilled chicken with quinoa, roasted vegetables and tahini drizzle.',
      price: 13.5,
      categoryId: categoryIds['Bowls'],
      calories: 540,
      prep: 20,
      allergens: ['Sesame'],
      dietaryTags: ['High Protein', 'Healthy'],
      featured: true,
    }),
    upsertMeal({
      name: 'Vegan Buddha Bowl',
      description: 'Chickpeas, avocado, kale, sweet potato and a lemon-herb dressing.',
      price: 12.0,
      categoryId: categoryIds['Bowls'],
      calories: 480,
      prep: 18,
      dietaryTags: ['Vegan', 'Vegetarian', 'Healthy'],
      featured: true,
    }),
    upsertMeal({
      name: 'Turkey Club Sandwich',
      description: 'Roast turkey, bacon, lettuce and tomato on toasted sourdough.',
      price: 11.25,
      categoryId: categoryIds['Sandwiches'],
      calories: 620,
      prep: 12,
      allergens: ['Gluten', 'Dairy'],
      dietaryTags: ['High Protein'],
    }),
    upsertMeal({
      name: 'Caesar Salad',
      description: 'Crisp romaine, parmesan, croutons and house Caesar dressing.',
      price: 9.75,
      categoryId: categoryIds['Salads'],
      calories: 380,
      prep: 10,
      allergens: ['Dairy', 'Gluten', 'Eggs', 'Fish'],
      dietaryTags: ['Vegetarian'],
    }),
    upsertMeal({
      name: 'Salmon Teriyaki',
      description: 'Glazed salmon fillet with steamed rice and seasonal greens.',
      price: 16.9,
      categoryId: categoryIds['Mains'],
      calories: 610,
      prep: 25,
      allergens: ['Fish', 'Soy', 'Sesame'],
      dietaryTags: ['High Protein', 'Healthy'],
      featured: true,
    }),
    upsertMeal({
      name: 'Margherita Flatbread',
      description: 'Wood-fired flatbread with tomato, fresh mozzarella and basil.',
      price: 10.5,
      categoryId: categoryIds['Mains'],
      calories: 560,
      prep: 15,
      allergens: ['Gluten', 'Dairy'],
      dietaryTags: ['Vegetarian'],
    }),
    upsertMeal({
      name: 'Avocado Toast',
      description: 'Smashed avocado, poached egg and chilli flakes on multigrain.',
      price: 8.5,
      categoryId: categoryIds['Breakfast'],
      calories: 420,
      prep: 10,
      allergens: ['Gluten', 'Eggs'],
      dietaryTags: ['Vegetarian', 'Healthy'],
    }),
    upsertMeal({
      name: 'Cold Brew Coffee',
      description: 'Slow-steeped cold brew over ice.',
      price: 4.25,
      categoryId: categoryIds['Beverages'],
      calories: 15,
      prep: 3,
      dietaryTags: ['Vegan'],
    }),
  ]);
  return meals;
}

async function seedCateringPackages() {
  const packages = [
    {
      name: 'Business Lunch Buffet',
      description: 'A balanced spread of mains, salads and sides for productive meetings.',
      pricePerPerson: 24.0,
      minGuests: 10,
      maxGuests: 80,
      includedItems: ['2 mains', 'Seasonal salad', 'Bread basket', 'Dessert'],
      suitableEventTypes: ['Corporate Meeting', 'Team Lunch', 'Training Day'],
      serviceTypes: ['Buffet', 'Delivery + Setup'],
      dietaryOptions: ['Vegetarian', 'Vegan', 'Gluten-Free'],
    },
    {
      name: 'Premium Conference Catering',
      description: 'Full-service catering for conferences and large company events.',
      pricePerPerson: 42.0,
      minGuests: 25,
      maxGuests: 250,
      includedItems: ['Welcome coffee', '3-course lunch', 'Afternoon snacks', 'Service staff'],
      suitableEventTypes: ['Conference', 'Product Launch', 'Annual Celebration'],
      serviceTypes: ['Full-Service Catering'],
      dietaryOptions: ['Vegetarian', 'Vegan', 'Halal', 'Gluten-Free'],
    },
    {
      name: 'Coffee Break Package',
      description: 'Artisan coffee, tea and pastries to keep the team energised.',
      pricePerPerson: 9.5,
      minGuests: 5,
      maxGuests: 100,
      includedItems: ['Coffee & tea', 'Assorted pastries', 'Fresh fruit'],
      suitableEventTypes: ['Corporate Meeting', 'Board Meeting'],
      serviceTypes: ['Coffee Break', 'Delivery Only'],
      dietaryOptions: ['Vegetarian'],
    },
  ];

  for (const p of packages) {
    const existing = await prisma.cateringPackage.findFirst({ where: { name: p.name } });
    const data = { ...p, pricePerPerson: new Prisma.Decimal(p.pricePerPerson) };
    if (existing) {
      await prisma.cateringPackage.update({ where: { id: existing.id }, data });
    } else {
      await prisma.cateringPackage.create({ data });
    }
  }
}

async function seedUsersAndCompany() {
  const [adminHash, companyHash, clientHash] = await Promise.all([
    hash('Admin123!'),
    hash('Password123!'),
    hash('Password123!'),
  ]);

  // Platform admin
  const platterAdmin = await prisma.user.upsert({
    where: { email: 'admin@platter.com' },
    update: { passwordHash: adminHash, role: UserRole.PLATTER_ADMIN, isEmailVerified: true },
    create: {
      email: 'admin@platter.com',
      passwordHash: adminHash,
      fullName: 'Platter Operations',
      phone: '+1 555 000 0001',
      role: UserRole.PLATTER_ADMIN,
      isEmailVerified: true,
    },
  });

  // Company admin
  const companyAdmin = await prisma.user.upsert({
    where: { email: 'company@platter.com' },
    update: { passwordHash: companyHash, role: UserRole.COMPANY_ADMIN, isEmailVerified: true },
    create: {
      email: 'company@platter.com',
      passwordHash: companyHash,
      fullName: 'Jordan Lee',
      phone: '+1 555 000 0002',
      role: UserRole.COMPANY_ADMIN,
      isEmailVerified: true,
    },
  });

  // Company (APPROVED)
  const company = await prisma.company.upsert({
    where: { email: 'company@platter.com' },
    update: { status: CompanyStatus.APPROVED },
    create: {
      name: 'TechFlow Inc.',
      email: 'company@platter.com',
      phone: '+1 555 000 0002',
      website: 'https://techflow.example.com',
      industry: 'Technology',
      size: '51-200',
      status: CompanyStatus.APPROVED,
      adminUserId: companyAdmin.id,
      billingEmail: 'billing@techflow.example.com',
      taxId: 'US-TECHFLOW-001',
      inviteCode: 'TECHFLOW-DEMO1',
      approvedAt: new Date(),
      approvedById: platterAdmin.id,
      dailySpendingLimit: new Prisma.Decimal(250),
    },
  });

  await prisma.user.update({ where: { id: companyAdmin.id }, data: { companyId: company.id } });
  await prisma.companyMember.upsert({
    where: { companyId_userId: { companyId: company.id, userId: companyAdmin.id } },
    update: { status: CompanyMemberStatus.ACTIVE, permissions: adminPerms },
    create: {
      companyId: company.id,
      userId: companyAdmin.id,
      roleInCompany: 'Administrator',
      status: CompanyMemberStatus.ACTIVE,
      permissions: adminPerms,
    },
  });

  // Client / employee (member of the company)
  const client = await prisma.user.upsert({
    where: { email: 'client@platter.com' },
    update: { passwordHash: clientHash, isEmailVerified: true, companyId: company.id },
    create: {
      email: 'client@platter.com',
      passwordHash: clientHash,
      fullName: 'Alex Morgan',
      phone: '+1 555 000 0003',
      role: UserRole.CLIENT,
      isEmailVerified: true,
      companyId: company.id,
      dietaryPreferences: ['High Protein', 'Low Carb'],
      allergyTags: ['Nuts'],
    },
  });

  await prisma.companyMember.upsert({
    where: { companyId_userId: { companyId: company.id, userId: client.id } },
    update: { status: CompanyMemberStatus.ACTIVE },
    create: {
      companyId: company.id,
      userId: client.id,
      department: 'Engineering',
      roleInCompany: 'Employee',
      status: CompanyMemberStatus.ACTIVE,
      spendingLimit: new Prisma.Decimal(100),
      permissions: { ...employeePerms, can_view_company_orders: true },
    },
  });

  // Addresses for the client
  const hasAddress = await prisma.address.findFirst({ where: { userId: client.id } });
  if (!hasAddress) {
    await prisma.address.createMany({
      data: [
        {
          userId: client.id,
          label: 'Office',
          street: '500 Howard St',
          city: 'San Francisco',
          state: 'CA',
          zip: '94105',
          isDefault: true,
        },
        {
          userId: client.id,
          label: 'Home',
          street: '88 King St',
          city: 'San Francisco',
          state: 'CA',
          zip: '94107',
        },
      ],
    });
  }

  return { platterAdmin, companyAdmin, company, client };
}

async function seedOrders(client: { id: string }, company: { id: string }, meals: { id: string; name: string; imageUrl: string | null; price: Prisma.Decimal }[]) {
  const existing = await prisma.order.findFirst({ where: { userId: client.id } });
  if (existing) return;

  const [m1, m2] = meals;
  const mk = (qty: number, m: { id: string; name: string; imageUrl: string | null; price: Prisma.Decimal }) => ({
    mealId: m.id,
    mealName: m.name,
    mealImageUrl: m.imageUrl,
    unitPrice: m.price,
    quantity: qty,
  });

  // Delivered order with full status history
  const sub1 = Number(m1.price) * 2 + Number(m2.price);
  await prisma.order.create({
    data: {
      orderNumber: 'ORD-DEMO-0001',
      userId: client.id,
      companyId: company.id,
      status: OrderStatus.DELIVERED,
      deliveryAddress: '500 Howard St, San Francisco, CA 94105',
      deliveryDate: new Date(Date.now() - 2 * 86400000),
      deliveryTime: '12:30 PM',
      subtotal: new Prisma.Decimal(sub1.toFixed(2)),
      deliveryFee: new Prisma.Decimal(4.99),
      tax: new Prisma.Decimal((sub1 * 0.08).toFixed(2)),
      total: new Prisma.Decimal((sub1 + 4.99 + sub1 * 0.08).toFixed(2)),
      paymentMethod: 'invoice',
      items: { create: [mk(2, m1), mk(1, m2)] },
      statusLogs: {
        create: [
          { status: OrderStatus.PENDING, note: 'Order placed', createdAt: new Date(Date.now() - 2.4 * 86400000) },
          { status: OrderStatus.CONFIRMED, createdAt: new Date(Date.now() - 2.3 * 86400000) },
          { status: OrderStatus.PREPARING, createdAt: new Date(Date.now() - 2.2 * 86400000) },
          { status: OrderStatus.OUT_FOR_DELIVERY, createdAt: new Date(Date.now() - 2.1 * 86400000) },
          { status: OrderStatus.DELIVERED, note: 'Delivered to reception', createdAt: new Date(Date.now() - 2 * 86400000) },
        ],
      },
    },
  });

  // In-progress order
  const sub2 = Number(m2.price) * 3;
  await prisma.order.create({
    data: {
      orderNumber: 'ORD-DEMO-0002',
      userId: client.id,
      companyId: company.id,
      status: OrderStatus.PREPARING,
      deliveryAddress: '500 Howard St, San Francisco, CA 94105',
      deliveryDate: new Date(Date.now() + 86400000),
      deliveryTime: '1:00 PM',
      subtotal: new Prisma.Decimal(sub2.toFixed(2)),
      deliveryFee: new Prisma.Decimal(4.99),
      tax: new Prisma.Decimal((sub2 * 0.08).toFixed(2)),
      total: new Prisma.Decimal((sub2 + 4.99 + sub2 * 0.08).toFixed(2)),
      paymentMethod: 'card',
      items: { create: [mk(3, m2)] },
      statusLogs: {
        create: [
          { status: OrderStatus.PENDING, note: 'Order placed' },
          { status: OrderStatus.CONFIRMED },
          { status: OrderStatus.PREPARING },
        ],
      },
    },
  });
}

async function seedGroupOrder(
  companyAdmin: { id: string },
  client: { id: string },
  company: { id: string },
  meals: { id: string; name: string; price: Prisma.Decimal }[],
) {
  const existing = await prisma.groupOrder.findUnique({ where: { joinCode: 'LUNCH-DEMO1' } });
  if (existing) return;

  const [m1, m2] = meals;
  await prisma.groupOrder.create({
    data: {
      name: 'Friday Team Lunch',
      creatorId: companyAdmin.id,
      companyId: company.id,
      status: GroupOrderStatus.OPEN,
      deliveryAddress: '500 Howard St, San Francisco, CA 94105',
      deliveryDate: new Date(Date.now() + 2 * 86400000),
      deliveryTime: '12:30 PM',
      orderDeadline: new Date(Date.now() + 1 * 86400000),
      joinCode: 'LUNCH-DEMO1',
      maxParticipants: 25,
      paymentMethod: 'invoice',
      estimatedTotal: new Prisma.Decimal((Number(m1.price) + Number(m2.price) * 2).toFixed(2)),
      participants: {
        create: [
          { userId: companyAdmin.id, hasSubmitted: false },
          {
            userId: client.id,
            department: 'Engineering',
            hasSubmitted: true,
            submittedAt: new Date(),
            items: {
              create: [
                { mealId: m1.id, mealName: m1.name, unitPrice: m1.price, quantity: 1 },
                { mealId: m2.id, mealName: m2.name, unitPrice: m2.price, quantity: 2 },
              ],
            },
          },
        ],
      },
    },
  });
}

async function seedCateringAndInvoice(companyAdmin: { id: string }, company: { id: string }) {
  const existing = await prisma.cateringRequest.findFirst({ where: { companyId: company.id } });
  if (existing) return;

  const request = await prisma.cateringRequest.create({
    data: {
      companyId: company.id,
      userId: companyAdmin.id,
      contactPerson: 'Jordan Lee',
      workEmail: 'events@techflow.example.com',
      phone: '+1 555 000 0002',
      eventType: 'Product Launch',
      eventDate: new Date(Date.now() + 14 * 86400000),
      eventTime: '6:00 PM',
      eventLocation: 'TechFlow HQ Rooftop',
      numberOfGuests: 60,
      dietaryRestrictions: ['Vegetarian', 'Gluten-Free'],
      serviceType: 'Full-Service Catering',
      budgetRange: '$2,500 – $5,000',
      specialRequests: 'Include a signature mocktail station.',
      status: CateringRequestStatus.QUOTED,
      quotedPrice: new Prisma.Decimal(3200),
      respondedAt: new Date(),
      quotes: {
        create: {
          amount: new Prisma.Decimal(3200),
          currency: 'USD',
          notes: 'Includes staff, setup and teardown.',
          status: CateringQuoteStatus.SENT,
        },
      },
    },
  });

  await prisma.invoice.create({
    data: {
      invoiceNumber: 'INV-DEMO-0001',
      companyId: company.id,
      cateringRequestId: request.id,
      type: InvoiceType.CATERING,
      subtotal: new Prisma.Decimal(3200),
      tax: new Prisma.Decimal(256),
      total: new Prisma.Decimal(3456),
      status: InvoiceStatus.PENDING,
      dueDate: new Date(Date.now() + 15 * 86400000),
      items: {
        create: {
          description: 'Catering — Product Launch (60 guests)',
          quantity: 1,
          unitPrice: new Prisma.Decimal(3200),
          total: new Prisma.Decimal(3200),
        },
      },
    },
  });
}

async function seedNotifications(client: { id: string }) {
  const existing = await prisma.notification.findFirst({ where: { userId: client.id } });
  if (existing) return;
  await prisma.notification.createMany({
    data: [
      {
        userId: client.id,
        type: NotificationType.ORDER_UPDATE,
        title: 'Order delivered',
        body: 'Order ORD-DEMO-0001 was delivered. Enjoy your meal!',
        isRead: true,
      },
      {
        userId: client.id,
        type: NotificationType.GROUP_ORDER_INVITE,
        title: 'Group order open',
        body: 'Friday Team Lunch is open — submit your meal before the deadline.',
      },
    ],
  });
}

async function seedFavoritesAndReviews(
  client: { id: string },
  meals: { id: string; name: string }[],
) {
  const [m1, m2] = meals;

  for (const m of [m1, m2]) {
    await prisma.favorite.upsert({
      where: { userId_mealId: { userId: client.id, mealId: m.id } },
      update: {},
      create: { userId: client.id, mealId: m.id },
    });
  }

  const reviews = [
    { meal: m1, rating: 5, comment: 'Absolutely delicious — fresh ingredients and a generous portion.' },
    { meal: m2, rating: 4, comment: 'Great flavour and travels well to the office. Would order again.' },
  ];
  for (const r of reviews) {
    await prisma.review.upsert({
      where: { userId_mealId: { userId: client.id, mealId: r.meal.id } },
      update: { rating: r.rating, comment: r.comment },
      create: { userId: client.id, mealId: r.meal.id, rating: r.rating, comment: r.comment },
    });
    // keep the meal's aggregate rating consistent with its reviews
    const agg = await prisma.review.aggregate({
      where: { mealId: r.meal.id },
      _avg: { rating: true },
      _count: { _all: true },
    });
    await prisma.meal.update({
      where: { id: r.meal.id },
      data: {
        rating: new Prisma.Decimal((agg._avg.rating ?? 0).toFixed(2)),
        reviewCount: agg._count._all,
      },
    });
  }
}

async function seedMealPrep(company: { id: string }, companyAdmin: { id: string }) {
  let pkg = await prisma.mealPrepPackage.findFirst({ where: { name: 'Weekly Office Lunch Plan' } });
  if (!pkg) {
    pkg = await prisma.mealPrepPackage.create({
      data: {
        name: 'Weekly Office Lunch Plan',
        description: 'A rotating selection of balanced lunches delivered every weekday.',
        duration: '4 Weeks',
        mealsPerDay: 1,
        price: new Prisma.Decimal(320),
        mealCategories: ['Bowls', 'Salads', 'Mains'],
        dietaryOptions: ['Vegetarian', 'High Protein'],
        deliveryDays: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'],
        isActive: true,
      },
    });
  }

  const existingPlan = await prisma.mealPrepPlan.findFirst({ where: { companyId: company.id } });
  if (!existingPlan) {
    await prisma.mealPrepPlan.create({
      data: {
        name: 'Engineering Team — Weekly Lunch',
        companyId: company.id,
        creatorId: companyAdmin.id,
        packageId: pkg.id,
        packageName: pkg.name,
        duration: '4 Weeks',
        mealsPerDay: 1,
        includesLunch: true,
        dietaryPreferences: ['High Protein', 'Vegetarian'],
        deliveryDays: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'],
        deliveryAddress: '500 Howard St, San Francisco, CA 94105',
        budget: new Prisma.Decimal(5200),
        status: MealPrepStatus.ACTIVE,
        startDate: new Date(Date.now() - 7 * 86400000),
        endDate: new Date(Date.now() + 21 * 86400000),
        nextDelivery: new Date(Date.now() + 86400000),
      },
    });
  }
}

async function seedDepartments(company: { id: string }) {
  for (const name of ['Engineering', 'Product', 'Design']) {
    await prisma.department.upsert({
      where: { companyId_name: { companyId: company.id, name } },
      update: {},
      create: { companyId: company.id, name },
    });
  }
}

async function main() {
  console.log('🌱 Seeding Platter Catering...');
  const categoryIds = await seedTaxonomy();
  const meals = await seedMeals(categoryIds);
  await seedCateringPackages();
  const { companyAdmin, company, client } = await seedUsersAndCompany();
  await seedOrders(client, company, meals);
  await seedGroupOrder(companyAdmin, client, company, meals);
  await seedCateringAndInvoice(companyAdmin, company);
  await seedNotifications(client);
  await seedFavoritesAndReviews(client, meals);
  await seedMealPrep(company, companyAdmin);
  await seedDepartments(company);

  console.log('✅ Seed complete.');
  console.log('   Demo accounts:');
  console.log('   • Client       client@platter.com  / Password123!');
  console.log('   • Company Admin company@platter.com / Password123!');
  console.log('   • Platter Admin admin@platter.com   / Admin123!');
  console.log('   Company invite code: TECHFLOW-DEMO1 · Group-order join code: LUNCH-DEMO1');
}

main()
  .catch((e) => {
    console.error('❌ Seed failed:', e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
