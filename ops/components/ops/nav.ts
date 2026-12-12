import { Activity, LayoutDashboard, Link2, MapPinned, MessageCircle, MessagesSquare, ScanSearch, UtensilsCrossed, Wallet, type LucideIcon } from "lucide-react";

export interface NavItem {
  title: string;
  href: "/" | "/recognitions" | "/recognize" | "/places" | "/instagram" | "/assistant" | "/menus" | "/api-health" | "/billing";
  icon: LucideIcon;
}

export const NAV: NavItem[] = [
  { title: "Overview", href: "/", icon: LayoutDashboard },
  { title: "Recognitions", href: "/recognitions", icon: ScanSearch },
  { title: "Recognize a link", href: "/recognize", icon: Link2 },
  { title: "Places", href: "/places", icon: MapPinned },
  { title: "Menus", href: "/menus", icon: UtensilsCrossed },
  { title: "Instagram", href: "/instagram", icon: MessageCircle },
  { title: "Assistant", href: "/assistant", icon: MessagesSquare },
  { title: "API health", href: "/api-health", icon: Activity },
  { title: "Billing", href: "/billing", icon: Wallet },
];
