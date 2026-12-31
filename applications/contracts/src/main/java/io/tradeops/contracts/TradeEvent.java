package io.tradeops.contracts;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
public record TradeEvent(@NotNull @Valid Trade trade, @NotNull Decision decision) {}
