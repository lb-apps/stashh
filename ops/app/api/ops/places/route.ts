import { opsRoute } from "@/lib/ops-route";
import { fetchPlaceOps } from "@/lib/services";

export const GET = opsRoute(fetchPlaceOps);
