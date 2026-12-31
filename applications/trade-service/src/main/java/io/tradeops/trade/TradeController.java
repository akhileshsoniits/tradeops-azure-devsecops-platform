package io.tradeops.trade;
import io.tradeops.contracts.*;
import io.micrometer.core.instrument.MeterRegistry;
import jakarta.validation.Valid;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.server.ResponseStatusException;
import java.time.Duration;

@RestController
@RequestMapping("/api")
class TradeController {
    private final RestClient risk;
    private final RestClient reporting;
    private final MeterRegistry meters;
    TradeController(@Value("${RISK_URL:http://localhost:8081}") String riskUrl,
                    @Value("${REPORTING_URL:http://localhost:8082}") String reportingUrl,
                    MeterRegistry meters) {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(2));
        factory.setReadTimeout(Duration.ofSeconds(4));
        this.risk=RestClient.builder().baseUrl(riskUrl).requestFactory(factory).build();
        this.reporting=RestClient.builder().baseUrl(reportingUrl).requestFactory(factory).build();
        this.meters=meters;
    }
    @PostMapping("/trades")
    TradeEvent submit(@Valid @RequestBody Trade trade) {
        try {
            Decision decision = risk.post().uri("/internal/risk/evaluate").body(trade).retrieve().body(Decision.class);
            if (decision == null) throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Risk unavailable");
            TradeEvent event=new TradeEvent(trade, decision);
            reporting.post().uri("/internal/reports/events").body(event).retrieve().toBodilessEntity();
            meters.counter("tradeops.trades", "outcome", decision.accepted() ? "accepted" : "rejected").increment();
            return event;
        } catch (HttpClientErrorException.Conflict ex) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Trade id already used");
        } catch (RestClientException ex) {
            meters.counter("tradeops.dependency.failures").increment();
            throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Dependency unavailable; retry with same trade id");
        }
    }
    @GetMapping("/reports/summary")
    Summary summary() {
        try { return reporting.get().uri("/internal/reports/summary").retrieve().body(Summary.class); }
        catch (RestClientException ex) { throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Reporting unavailable"); }
    }
    @PostMapping("/reports/eod")
    Summary eod(@RequestBody Signoff input) {
        if (!input.businessSignedOff()) throw new ResponseStatusException(HttpStatus.CONFLICT, "Business sign-off required");
        try { return reporting.post().uri("/internal/reports/eod").body(input).retrieve().body(Summary.class); }
        catch (RestClientException ex) { throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Reporting unavailable"); }
    }
    record Signoff(boolean businessSignedOff) {}
}
