package io.tradeops.contracts;
import java.math.BigDecimal;
public record Summary(int total, int accepted, int rejected, BigDecimal acceptedNotional) {}
