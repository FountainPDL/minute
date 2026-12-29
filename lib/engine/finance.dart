import 'dart:math' as math;

/// Level monthly payment for an amortised loan.
double monthlyPayment(double principal, double annualRatePct, int months) {
  if (months <= 0) throw const FormatException('Term must be at least 1 month');
  final r = annualRatePct / 100 / 12;
  if (r == 0) return principal / months;
  return principal * r / (1 - math.pow(1 + r, -months));
}

double compound(double principal, double annualRatePct, double years, int perYear) =>
    principal * math.pow(1 + annualRatePct / 100 / perYear, perYear * years);

/// Value of a starting amount plus a deposit at the end of every month.
double savingsGrowth(double start, double monthly, double annualRatePct, int months) {
  var total = start;
  final r = annualRatePct / 100 / 12;
  for (var i = 0; i < months; i++) {
    total = total * (1 + r) + monthly;
  }
  return total;
}

/// Months needed to clear a debt with a fixed payment.
int payoffMonths(double balance, double annualRatePct, double payment) {
  final r = annualRatePct / 100 / 12;
  if (payment <= balance * r) {
    throw const FormatException('Payment does not cover the monthly interest');
  }
  var b = balance;
  var n = 0;
  while (b > 0.005) {
    b = b * (1 + r) - payment;
    n++;
    if (n > 1200) throw const FormatException('Would take over 100 years');
  }
  return n;
}
