package io.tradeops.risk;
import io.tradeops.contracts.*;
import java.math.BigDecimal;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;
class RiskPolicyTest {
    private Trade trade(int quantity, String price) { return new Trade(UUID.randomUUID(), "DEMO", Trade.Side.BUY, quantity, new BigDecimal(price)); }
    @Test void acceptsWithinDemoLimits() { assertTrue(RiskPolicy.evaluate(trade(10,"25")).accepted()); }
    @Test void rejectsLargeQuantity() { assertEquals("DEMO_QUANTITY_LIMIT",RiskPolicy.evaluate(trade(1001,"1")).reason()); }
    @Test void rejectsLargeNotional() { assertEquals("DEMO_NOTIONAL_LIMIT",RiskPolicy.evaluate(trade(1000,"25.01")).reason()); }
    @Test void exactBoundaryAccepted() { assertTrue(RiskPolicy.evaluate(trade(1000,"25")).accepted()); }
}
