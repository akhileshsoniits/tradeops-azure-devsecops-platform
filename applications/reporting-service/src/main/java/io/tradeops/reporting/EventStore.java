package io.tradeops.reporting;
import io.tradeops.contracts.*;
import org.springframework.stereotype.Service;
import java.math.BigDecimal;
import java.util.LinkedHashMap;
import java.util.UUID;

@Service
public class EventStore {
    private static final int CAPACITY = 5000;
    private final LinkedHashMap<UUID, TradeEvent> events = new LinkedHashMap<>();

    public enum Outcome { CREATED, REPLAY, CONFLICT, FULL }

    public synchronized Outcome record(TradeEvent event) {
        UUID id = event.trade().id();
        TradeEvent existing = events.get(id);
        if (existing != null) return equivalent(existing, event) ? Outcome.REPLAY : Outcome.CONFLICT;
        if (events.size() >= CAPACITY) return Outcome.FULL;
        events.put(id, event);
        return Outcome.CREATED;
    }

    private static boolean equivalent(TradeEvent a, TradeEvent b) {
        Trade x = a.trade(), y = b.trade();
        return x.id().equals(y.id()) && x.symbol().equals(y.symbol()) && x.side()==y.side()
            && x.quantity().equals(y.quantity()) && x.price().compareTo(y.price())==0
            && a.decision().equals(b.decision());
    }

    public synchronized Summary summary() {
        int accepted=0;
        BigDecimal notional=BigDecimal.ZERO;
        for (TradeEvent event : events.values()) {
            if (event.decision().accepted()) {
                accepted++;
                notional=notional.add(event.trade().notional());
            }
        }
        return new Summary(events.size(), accepted, events.size()-accepted, notional);
    }
}
