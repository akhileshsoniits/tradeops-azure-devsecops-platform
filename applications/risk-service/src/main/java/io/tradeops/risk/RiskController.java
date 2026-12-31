package io.tradeops.risk;
import io.tradeops.contracts.*;
import io.micrometer.core.instrument.MeterRegistry;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/internal/risk")
class RiskController {
    private final MeterRegistry meters;
    RiskController(MeterRegistry meters) { this.meters = meters; }
    @PostMapping("/evaluate")
    Decision evaluate(@Valid @RequestBody Trade trade) {
        Decision decision = RiskPolicy.evaluate(trade);
        meters.counter("tradeops.risk.decisions", "outcome", decision.accepted() ? "accepted" : "rejected").increment();
        return decision;
    }
}
