package io.tradeops.reporting;
import io.tradeops.contracts.*;
import io.micrometer.core.instrument.MeterRegistry;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import java.util.Map;

@RestController
@RequestMapping("/internal/reports")
class ReportingController {
    private final EventStore store;
    private final MeterRegistry meters;
    ReportingController(EventStore store, MeterRegistry meters) { this.store=store; this.meters=meters; }
    @PostMapping("/events")
    Map<String,String> record(@Valid @RequestBody TradeEvent event) {
        EventStore.Outcome result = store.record(event);
        if (result == EventStore.Outcome.CONFLICT) throw new ResponseStatusException(HttpStatus.CONFLICT, "Trade id already used");
        if (result == EventStore.Outcome.FULL) throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Demo store full");
        meters.counter("tradeops.reporting.events", "outcome", result.name().toLowerCase(java.util.Locale.ROOT)).increment();
        return Map.of("status", result.name());
    }
    @GetMapping("/summary") Summary summary() { return store.summary(); }
    @PostMapping("/eod")
    Summary snapshot(@RequestBody Signoff input) {
        if (!input.businessSignedOff()) throw new ResponseStatusException(HttpStatus.CONFLICT, "Business sign-off required");
        return store.summary();
    }
    record Signoff(boolean businessSignedOff) {}
}
