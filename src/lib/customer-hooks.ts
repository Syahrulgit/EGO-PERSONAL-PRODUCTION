import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { toast } from "sonner";
import type {
  CustomerApprovalStatus,
  CustomerRecord,
} from "./customer-management";
import { supabase } from "./supabase";

export const ownerCustomersQueryKey = ["ego", "owner-customers"] as const;

export function useOwnerCustomers(enabled = true) {
  return useQuery({
    queryKey: ownerCustomersQueryKey,
    enabled: Boolean(supabase) && enabled,
    refetchInterval: 30_000,
    queryFn: async () => {
      if (!supabase) throw new Error("Koneksi Supabase belum tersedia.");
      const { data, error } = await supabase.rpc("owner_list_customers");
      if (error) throw new Error(error.message);
      return (data ?? []) as CustomerRecord[];
    },
  });
}

export function useSetCustomerApproval() {
  const queryClient = useQueryClient();

  return useMutation({
    mutationFn: async (input: {
      userId: string;
      status: "approved" | "rejected";
    }) => {
      if (!supabase) throw new Error("Koneksi Supabase belum tersedia.");
      const { data, error } = await supabase.rpc("owner_set_customer_approval", {
        p_customer_id: input.userId,
        p_status: input.status,
      });
      if (error) throw new Error(error.message);
      return {
        status: data as CustomerApprovalStatus,
        requestedStatus: input.status,
      };
    },
    onSuccess: async ({ requestedStatus }) => {
      await queryClient.invalidateQueries({ queryKey: ownerCustomersQueryKey });
      toast.success(
        requestedStatus === "approved"
          ? "Pengguna berhasil disetujui."
          : "Akses pengguna berhasil ditolak."
      );
    },
    onError: (error) => {
      toast.error(
        error instanceof Error
          ? error.message
          : "Gagal memperbarui persetujuan pengguna."
      );
    },
  });
}
