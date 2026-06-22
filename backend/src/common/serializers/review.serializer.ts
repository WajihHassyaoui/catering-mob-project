import { Prisma } from '@prisma/client';

type ReviewWithMeal = Prisma.ReviewGetPayload<{
  include: { meal: { select: { name: true } } };
}>;

export function serializeReview(review: ReviewWithMeal) {
  return {
    id: review.id,
    mealId: review.mealId,
    mealName: review.meal?.name ?? '',
    rating: review.rating,
    comment: review.comment,
    createdAt: review.createdAt,
  };
}
