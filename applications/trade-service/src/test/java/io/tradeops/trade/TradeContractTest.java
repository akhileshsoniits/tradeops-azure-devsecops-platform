package io.tradeops.trade;
import io.tradeops.contracts.Trade;
import jakarta.validation.Validation;
import org.junit.jupiter.api.Test;
import java.math.BigDecimal;
import java.util.UUID;
import static org.junit.jupiter.api.Assertions.*;
class TradeContractTest {
  @Test void validatesPositiveQuantityAndSymbol() {
    try (var factory = Validation.buildDefaultValidatorFactory()) {
      var validator=factory.getValidator();
      assertFalse(validator.validate(new Trade(UUID.randomUUID(),"bad!",Trade.Side.BUY,0,new BigDecimal("10"))).isEmpty());
      assertTrue(validator.validate(new Trade(UUID.randomUUID(),"DEMO",Trade.Side.BUY,1,new BigDecimal("10.00"))).isEmpty());
    }
  }
}
