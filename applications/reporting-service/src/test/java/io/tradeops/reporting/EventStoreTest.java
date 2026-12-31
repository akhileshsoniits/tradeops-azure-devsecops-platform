package io.tradeops.reporting;
import io.tradeops.contracts.*;
import java.math.BigDecimal;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;
class EventStoreTest {
    @Test void retriesAreIdempotentAndConflictsRejected() {
        EventStore store=new EventStore();
        UUID id=UUID.randomUUID();
        Trade event=new Trade(id,"DEMO",Trade.Side.BUY,2,new BigDecimal("25.00"));
        TradeEvent accepted=new TradeEvent(event,new Decision(true,"DEMO_CHECK_PASSED"));
        assertEquals(EventStore.Outcome.CREATED,store.record(accepted));
        assertEquals(EventStore.Outcome.REPLAY,store.record(accepted));
        TradeEvent changed=new TradeEvent(new Trade(id,"DEMO",Trade.Side.BUY,3,new BigDecimal("25.00")),accepted.decision());
        assertEquals(EventStore.Outcome.CONFLICT,store.record(changed));
        assertEquals(1,store.summary().total());
        assertEquals(new BigDecimal("50.00"),store.summary().acceptedNotional());
    }
    @Test void rejectedTradeExcludedFromNotional() {
        EventStore store=new EventStore();
        store.record(new TradeEvent(new Trade(UUID.randomUUID(),"DEMO",Trade.Side.SELL,2000,new BigDecimal("100")), new Decision(false,"DEMO_QUANTITY_LIMIT")));
        assertEquals(1,store.summary().rejected());
        assertEquals(BigDecimal.ZERO,store.summary().acceptedNotional());
    }
}
