package io.tradeops.risk;
import io.tradeops.contracts.*;
import java.math.BigDecimal;

/** Illustrative test policy, not investment advice or a real risk model. */
public final class RiskPolicy {
    private static final int MAX_QUANTITY = 1000;
    private static final BigDecimal MAX_NOTIONAL = new BigDecimal("25000");
    private RiskPolicy() {}
    public static Decision evaluate(Trade trade) {
        if (trade.quantity() > MAX_QUANTITY) return new Decision(false, "DEMO_QUANTITY_LIMIT");
        if (trade.notional().compareTo(MAX_NOTIONAL) > 0) return new Decision(false, "DEMO_NOTIONAL_LIMIT");
        return new Decision(true, "DEMO_CHECK_PASSED");
    }
}
