package io.tradeops.contracts;

import jakarta.validation.constraints.*;
import java.math.BigDecimal;
import java.util.UUID;

/** Synthetic trade request; never routes a real order. */
public record Trade(
    @NotNull UUID id,
    @NotBlank @Pattern(regexp = "[A-Z][A-Z0-9]{0,9}") String symbol,
    @NotNull Side side,
    @NotNull @Min(1) @Max(1000000) Integer quantity,
    @NotNull @DecimalMin("0.01") @DecimalMax("1000000") @Digits(integer=7, fraction=2) BigDecimal price
) {
    public enum Side { BUY, SELL }
    public BigDecimal notional() {
        return price.multiply(BigDecimal.valueOf(quantity));
    }
}
