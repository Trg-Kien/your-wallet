import {
  HttpError,
  handleCorsAndMethod,
  isPlainObject,
  readJsonBody,
  sendError,
  sendJson,
} from './_lib/http.mjs';

const MAX_BODY_BYTES = 256 * 1024;

function isSafeInt(value) {
  return typeof value === 'number' && Number.isInteger(value) && Number.isSafeInteger(value);
}

function isNonNegInt(value) {
  return isSafeInt(value) && value >= 0;
}

function computeBudgetStatus(spent, limit) {
  if (limit <= 0) return 'normal';
  if (spent > limit) return 'exceeded';
  if (spent * 10 >= limit * 9) return 'nearLimit';
  return 'normal';
}

function validateInput(body) {
  if (!isSafeInt(body.year) || body.year < 2000 || body.year > 2100) {
    throw new HttpError(400, 'INVALID_INPUT', 'year must be an integer between 2000 and 2100.');
  }

  if (!isSafeInt(body.month) || body.month < 1 || body.month > 12) {
    throw new HttpError(400, 'INVALID_INPUT', 'month must be an integer between 1 and 12.');
  }

  if (
    body.totalBudgetOverride !== undefined &&
    body.totalBudgetOverride !== null &&
    !isNonNegInt(body.totalBudgetOverride)
  ) {
    throw new HttpError(
      400,
      'INVALID_INPUT',
      'totalBudgetOverride must be null or a non-negative integer.',
    );
  }

  if (!Array.isArray(body.budgets)) {
    throw new HttpError(400, 'INVALID_INPUT', 'budgets must be an array.');
  }

  for (let i = 0; i < body.budgets.length; i += 1) {
    const item = body.budgets[i];
    if (!isPlainObject(item)) {
      throw new HttpError(400, 'INVALID_INPUT', `budgets[${i}] must be an object.`);
    }
    if (typeof item.categoryId !== 'string' || item.categoryId.trim().length === 0) {
      throw new HttpError(
        400,
        'INVALID_INPUT',
        `budgets[${i}].categoryId must be a non-empty string.`,
      );
    }
    if (item.name !== undefined && item.name !== null && typeof item.name !== 'string') {
      throw new HttpError(400, 'INVALID_INPUT', `budgets[${i}].name must be a string.`);
    }
    if (!isNonNegInt(item.amount)) {
      throw new HttpError(
        400,
        'INVALID_INPUT',
        `budgets[${i}].amount must be a non-negative integer.`,
      );
    }
    if (!isSafeInt(item.month)) {
      throw new HttpError(400, 'INVALID_INPUT', `budgets[${i}].month must be an integer.`);
    }
    if (!isSafeInt(item.year)) {
      throw new HttpError(400, 'INVALID_INPUT', `budgets[${i}].year must be an integer.`);
    }
    if (item.isActive !== undefined && typeof item.isActive !== 'boolean') {
      throw new HttpError(400, 'INVALID_INPUT', `budgets[${i}].isActive must be a boolean.`);
    }
  }

  if (!isPlainObject(body.spentByCategoryId)) {
    throw new HttpError(400, 'INVALID_INPUT', 'spentByCategoryId must be an object.');
  }

  for (const [categoryId, spent] of Object.entries(body.spentByCategoryId)) {
    if (!isNonNegInt(spent)) {
      throw new HttpError(
        400,
        'INVALID_INPUT',
        `spentByCategoryId["${categoryId}"] must be a non-negative integer.`,
      );
    }
  }

  if (body.categoryNames !== undefined) {
    if (!isPlainObject(body.categoryNames)) {
      throw new HttpError(400, 'INVALID_INPUT', 'categoryNames must be an object.');
    }
    for (const [categoryId, name] of Object.entries(body.categoryNames)) {
      if (typeof name !== 'string') {
        throw new HttpError(
          400,
          'INVALID_INPUT',
          `categoryNames["${categoryId}"] must be a string.`,
        );
      }
    }
  }
}

export function buildMonthSummaryPayload(input) {
  const {
    year,
    month,
    totalBudgetOverride = null,
    budgets,
    spentByCategoryId,
    categoryNames = {},
  } = input;

  const limits = new Map();
  const budgetNames = new Map();

  for (const b of budgets) {
    const isActive = b.isActive ?? true;
    if (!isActive || b.year !== year || b.month !== month) {
      continue;
    }
    limits.set(b.categoryId, (limits.get(b.categoryId) ?? 0) + b.amount);
    budgetNames.set(b.categoryId, b.name ?? '');
  }

  const categories = [];
  let categoryBudgetTotal = 0;

  for (const [categoryId, limit] of limits.entries()) {
    categoryBudgetTotal += limit;
    const spent = Object.hasOwn(spentByCategoryId, categoryId)
      ? spentByCategoryId[categoryId]
      : 0;
    const ratio = limit <= 0 ? 0 : Math.min(1, Math.max(0, spent / limit));
    categories.push({
      categoryId,
      name: budgetNames.get(categoryId) ?? '',
      spent,
      limit,
      ratio,
      status: computeBudgetStatus(spent, limit),
    });
  }

  const totalBudget = totalBudgetOverride ?? categoryBudgetTotal;
  let totalSpent = 0;
  let topId = null;
  let topSpent = 0;

  for (const [categoryId, spent] of Object.entries(spentByCategoryId)) {
    totalSpent += spent;
    if (spent > topSpent) {
      topId = categoryId;
      topSpent = spent;
    }
  }

  let topCategoryName = null;
  if (topId !== null) {
    topCategoryName =
      (Object.hasOwn(categoryNames, topId) ? categoryNames[topId] : undefined) ??
      budgetNames.get(topId) ??
      'Khác';
  }

  return {
    year,
    month,
    totalBudget,
    totalSpent,
    difference: totalBudget - totalSpent,
    isOverBudget: totalBudget > 0 && totalSpent > totalBudget,
    topCategoryName,
    topCategorySpent: topSpent,
    categories,
  };
}

export default async function handler(req, res) {
  const { handled } = handleCorsAndMethod(req, res, ['POST']);
  if (handled) return;

  try {
    const body = await readJsonBody(req, { maxBytes: MAX_BODY_BYTES });
    validateInput(body);
    const summary = buildMonthSummaryPayload(body);

    sendJson(res, 200, {
      ok: true,
      summary,
    });
  } catch (err) {
    if (err instanceof HttpError) {
      sendError(res, err.statusCode, err.error, err.message);
      return;
    }
    sendError(res, 500, 'INTERNAL_ERROR', 'Unexpected error computing budget summary.');
  }
}
